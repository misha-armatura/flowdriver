// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "core/grpc_handler.hpp"
#include "grpc_reflection_v1alpha.pb.h"
#include "core/error.hpp"
#include <chrono>
#include <thread>
#include <grpcpp/create_channel.h>
#include <grpcpp/impl/rpc_method.h>
#include <google/protobuf/compiler/importer.h>
#include <google/protobuf/dynamic_message.h>
#include <google/protobuf/util/json_util.h>
#include <google/protobuf/descriptor.pb.h>
#include <iostream>
#include <filesystem>
#include <nlohmann/json.hpp>
#include <utility>
#include <unordered_set>

namespace {
    inline auto JsonStringToMessage(const std::string& json_string, google::protobuf::Message* message) {
        return google::protobuf::util::JsonStringToMessage(json_string, message);
    }
    
    inline auto MessageToJsonString(const google::protobuf::Message& message, std::string* json_string) {
        google::protobuf::util::JsonPrintOptions options;
        options.add_whitespace = true;
        return google::protobuf::util::MessageToJsonString(message, json_string, options);
    }
}

namespace flowdriver {

using json = nlohmann::json;

void GrpcHandler::ErrorCollector::AddError(const std::string&, int, int, const std::string&) {}

void GrpcHandler::ErrorCollector::RecordError(absl::string_view, int, int, absl::string_view) {}

GrpcHandler::GrpcHandler(QObject* parent) 
    : ProtocolHandler(parent)
    , m_sourceTree(std::make_unique<google::protobuf::compiler::DiskSourceTree>())
    , m_errorCollector(std::make_unique<ErrorCollector>())
    , m_messageFactory(std::make_unique<google::protobuf::DynamicMessageFactory>())
    , m_descriptorPool(m_importer ? m_importer->pool() : nullptr)
    , m_streamingCq(std::make_unique<grpc::CompletionQueue>())
{
    m_importer = std::make_unique<google::protobuf::compiler::Importer>(m_sourceTree.get(), m_errorCollector.get());
    resetDescriptorState(m_importer->pool());
}

GrpcHandler::~GrpcHandler() {
    if (m_streamingActive.load()) {
        cancelStream();
    } else if (m_streamingThread && m_streamingThread->joinable()) {
        m_streamingThread->join();
    }
}

void GrpcHandler::loadProtoFile(const std::string& path) {
    try {
        std::filesystem::path proto_path(path);
        auto proto_dir = proto_path.parent_path().string();
        auto proto_file = proto_path.filename().string();

        m_sourceTree = std::make_unique<google::protobuf::compiler::DiskSourceTree>();
        m_sourceTree->MapPath("", proto_dir);
        m_importer = std::make_unique<google::protobuf::compiler::Importer>(m_sourceTree.get(), m_errorCollector.get());
        resetDescriptorState(m_importer->pool());

        m_currentFile = m_importer->Import(proto_file);
        if (!m_currentFile) {
            throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to import proto file");
        }
        m_reflectedServices.clear();
        m_serviceMethods.clear();
    } catch (const std::exception& e) {
        throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to load proto file: " + std::string(e.what()));
    }
}

void GrpcHandler::loadServerReflection() {
    if (m_endpoint.empty()) {
        throw Error(ErrorCode::INVALID_ARGUMENT, "gRPC endpoint is empty");
    }
    if (!m_channel || !m_genericStub) {
        createChannel();
    }

    grpc::ClientContext context;
    context.set_deadline(std::chrono::system_clock::now() + std::chrono::seconds(15));
    grpc::CompletionQueue cq;
    auto stream = m_genericStub->PrepareCall(&context,
                                             "/grpc.reflection.v1alpha.ServerReflection/ServerReflectionInfo",
                                             &cq);
    if (!stream) {
        throw Error(ErrorCode::NETWORK_ERROR, "Failed to start gRPC reflection call");
    }

    bool ok = false;
    stream->StartCall(reinterpret_cast<void*>(1));
    if (!waitForStreamTag(cq, reinterpret_cast<void*>(1), &ok) || !ok) {
        throw Error(ErrorCode::NETWORK_ERROR, "Failed to start gRPC reflection stream");
    }

    auto toBuffer = [](const google::protobuf::Message& message) {
        std::string bytes;
        if (!message.SerializeToString(&bytes)) {
            throw Error(ErrorCode::PARSE_ERROR, "Failed to serialize reflection request");
        }
        grpc::Slice slice(bytes);
        return grpc::ByteBuffer(&slice, 1);
    };

    auto fromBuffer = [](const grpc::ByteBuffer& buffer) {
        std::string bytes;
        std::vector<grpc::Slice> slices;
        buffer.Dump(&slices);
        for (const auto& slice : slices) {
            bytes.append(reinterpret_cast<const char*>(slice.begin()), slice.size());
        }
        ::flowdriver::internal::reflection::v1alpha::ServerReflectionResponse response;
        if (!response.ParseFromString(bytes)) {
            throw Error(ErrorCode::PARSE_ERROR, "Failed to parse reflection response");
        }
        return response;
    };

    auto requestResponse = [&](const ::flowdriver::internal::reflection::v1alpha::ServerReflectionRequest& request) {
        grpc::ByteBuffer request_buffer = toBuffer(request);
        stream->Write(request_buffer, reinterpret_cast<void*>(2));
        if (!waitForStreamTag(cq, reinterpret_cast<void*>(2), &ok) || !ok) {
            throw Error(ErrorCode::NETWORK_ERROR, "Failed to write gRPC reflection request");
        }

        grpc::ByteBuffer response_buffer;
        stream->Read(&response_buffer, reinterpret_cast<void*>(3));
        if (!waitForStreamTag(cq, reinterpret_cast<void*>(3), &ok) || !ok) {
            throw Error(ErrorCode::NETWORK_ERROR, "Failed to read gRPC reflection response");
        }
        return fromBuffer(response_buffer);
    };

    ::flowdriver::internal::reflection::v1alpha::ServerReflectionRequest list_request;
    list_request.set_list_services("*");
    auto list_response = requestResponse(list_request);
    if (list_response.has_error_response()) {
        throw Error(ErrorCode::NETWORK_ERROR, "gRPC reflection failed: " + list_response.error_response().error_message());
    }

    std::vector<std::string> services;
    for (const auto& service : list_response.list_services_response().service()) {
        const std::string name = service.name();
        if (name != "grpc.reflection.v1alpha.ServerReflection" &&
            name != "grpc.reflection.v1.ServerReflection") {
            services.push_back(name);
        }
    }
    if (services.empty()) {
        throw Error(ErrorCode::INVALID_STATE, "gRPC reflection returned no application services");
    }

    std::vector<google::protobuf::FileDescriptorProto> files;
    std::unordered_set<std::string> seen_files;
    for (const auto& service : services) {
        ::flowdriver::internal::reflection::v1alpha::ServerReflectionRequest file_request;
        file_request.set_file_containing_symbol(service);
        auto file_response = requestResponse(file_request);
        if (file_response.has_error_response()) {
            throw Error(ErrorCode::NETWORK_ERROR, "gRPC reflection failed for " + service + ": " + file_response.error_response().error_message());
        }

        for (const auto& bytes : file_response.file_descriptor_response().file_descriptor_proto()) {
            google::protobuf::FileDescriptorProto file;
            if (!file.ParseFromString(bytes)) {
                throw Error(ErrorCode::PARSE_ERROR, "Failed to parse reflected file descriptor");
            }
            if (seen_files.insert(file.name()).second) {
                files.push_back(std::move(file));
            }
        }
    }

    stream->WritesDone(reinterpret_cast<void*>(4));
    waitForStreamTag(cq, reinterpret_cast<void*>(4), &ok);
    grpc::Status status;
    stream->Finish(&status, reinterpret_cast<void*>(5));
    if (waitForStreamTag(cq, reinterpret_cast<void*>(5), &ok) && !status.ok()) {
        throw Error(ErrorCode::NETWORK_ERROR, "gRPC reflection stream failed: " + status.error_message());
    }


    auto hasRequiredFields = [](const google::protobuf::FileDescriptorProto& file) {
        auto message_has_required = [](const google::protobuf::DescriptorProto& message, const auto& self) -> bool {
            for (const auto& field : message.field()) {
                if (field.label() == google::protobuf::FieldDescriptorProto::LABEL_REQUIRED) {
                    return true;
                }
            }
            for (const auto& nested : message.nested_type()) {
                if (self(nested, self)) {
                    return true;
                }
            }
            return false;
        };
        for (const auto& message : file.message_type()) {
            if (message_has_required(message, message_has_required)) {
                return true;
            }
        }
        return false;
    };

    for (auto& file : files) {
        if (file.syntax() == "proto3" && hasRequiredFields(file)) {
            file.clear_syntax();
        }
    }

    auto pool = std::make_unique<google::protobuf::DescriptorPool>();
    bool progress = true;
    while (!files.empty() && progress) {
        progress = false;
        for (auto it = files.begin(); it != files.end();) {
            if (pool->BuildFile(*it)) {
                it = files.erase(it);
                progress = true;
            } else {
                ++it;
            }
        }
    }
    if (!files.empty()) {
        throw Error(ErrorCode::PARSE_ERROR, "Failed to build reflected gRPC descriptors");
    }

    m_reflectionPool = std::move(pool);
    resetDescriptorState(m_reflectionPool.get());
    m_reflectedServices = std::move(services);
    m_serviceMethods.clear();
    if (!m_reflectedServices.empty()) {
        m_currentService = findService(m_reflectedServices.front());
        m_currentFile = m_currentService ? m_currentService->file() : nullptr;
    }
}

const google::protobuf::ServiceDescriptor* GrpcHandler::findService(const std::string& service) const {
    if (!m_descriptorPool) {
        return nullptr;
    }
    if (const auto* service_desc = m_descriptorPool->FindServiceByName(service)) {
        return service_desc;
    }
    if (m_currentFile) {
        if (const auto* service_desc = m_currentFile->FindServiceByName(service)) {
            return service_desc;
        }
        const size_t dot_pos = service.find('.');
        if (dot_pos != std::string::npos) {
            if (const auto* service_desc = m_currentFile->FindServiceByName(service.substr(dot_pos + 1))) {
                return service_desc;
            }
        }
        const std::string package(m_currentFile->package());
        if (!package.empty()) {
            return m_descriptorPool->FindServiceByName(package + "." + service);
        }
    }
    return nullptr;
}

void GrpcHandler::resetDescriptorState(const google::protobuf::DescriptorPool* pool) {
    m_descriptorPool = pool;
    m_currentFile = nullptr;
    m_currentService = nullptr;
    m_currentMethod = nullptr;
    m_messageFactory = std::make_unique<google::protobuf::DynamicMessageFactory>(pool);
}

QStringList GrpcHandler::getAvailableServices() const {
    QStringList services;
    if (!m_reflectedServices.empty()) {
        for (const auto& service : m_reflectedServices) {
            services.append(QString::fromStdString(service));
        }
        return services;
    }
    if (m_currentFile) {
        for (int i = 0; i < m_currentFile->service_count(); i++) {
            services.append(QString::fromStdString(std::string(m_currentFile->service(i)->full_name())));
        }
    }
    return services;
}

QStringList GrpcHandler::getServiceMethods(const std::string& service) const {
    QStringList methods;
    const google::protobuf::ServiceDescriptor* service_desc = findService(service);
    if (!service_desc) {
        return methods;
    }

    for (int i = 0; i < service_desc->method_count(); i++) {
        auto method = service_desc->method(i);
        methods.append(QString::fromStdString(std::string(method->name())));
    }
    return methods;
}

void GrpcHandler::setService(const std::string& service) {
    m_currentService = findService(service);
    if (!m_currentService) {
        throw Error(ErrorCode::INVALID_ARGUMENT, "Service not found: " + service);
    }
    m_currentFile = m_currentService->file();
    m_currentMethod = nullptr;
}

void GrpcHandler::setMethod(const std::string& method) {
    if (!m_currentService) {
        throw Error(ErrorCode::INVALID_STATE, "No service selected");
    }
    m_currentMethod = m_currentService->FindMethodByName(method);
    if (!m_currentMethod) {
        throw Error(ErrorCode::INVALID_CONFIG, "Method not found: " + method);
    }
}

void GrpcHandler::setEndpoint(const std::string& endpoint) {
    m_endpoint = endpoint;
    createChannel();
}

void GrpcHandler::setUseSSL(bool use_ssl) {
    m_useSsl = use_ssl;
    createChannel();
}

void GrpcHandler::setSslCredentials(const std::string& root_cert_pem,
                                    const std::string& client_cert_pem,
                                    const std::string& client_key_pem) {
    m_rootCertPem = root_cert_pem;
    m_clientCertPem = client_cert_pem;
    m_clientKeyPem = client_key_pem;
    if (m_useSsl) {
        createChannel();
    }
}

void GrpcHandler::createChannel() {
    grpc::ChannelArguments args;
    args.SetInt(GRPC_ARG_MAX_RECEIVE_MESSAGE_LENGTH, -1);
    args.SetInt(GRPC_ARG_MAX_SEND_MESSAGE_LENGTH, -1);
    
    if (m_useSsl) {
        grpc::SslCredentialsOptions ssl_opts;
        if (!m_rootCertPem.empty()) {
            ssl_opts.pem_root_certs = m_rootCertPem;
        }
        if (!m_clientCertPem.empty() && !m_clientKeyPem.empty()) {
            ssl_opts.pem_cert_chain = m_clientCertPem;
            ssl_opts.pem_private_key = m_clientKeyPem;
        }
        m_channel = grpc::CreateCustomChannel(m_endpoint, grpc::SslCredentials(ssl_opts), args);
    } else {
        m_channel = grpc::CreateCustomChannel(m_endpoint, grpc::InsecureChannelCredentials(), args);
    }
    
    m_genericStub = std::make_unique<grpc::GenericStub>(m_channel);
}

RequestResult GrpcHandler::execute(const RequestConfig& config) {
    RequestResult result;
    try {
        if (config.url.empty()) {
            throw Error(ErrorCode::INVALID_ARGUMENT, "gRPC endpoint is empty");
        }
        if (!m_currentMethod) {
            throw Error(ErrorCode::INVALID_ARGUMENT, "No method selected");
        }
        
        if (!m_channel || !m_genericStub) {
            createChannel();
        }
        
        executeMethod(config, result);
        return result;
    } catch (const Error& e) {
        throw;
    } catch (const std::exception& e) {
        throw Error(ErrorCode::INTERNAL_ERROR, std::string("gRPC execution failed: ") + e.what());
    }
}

void GrpcHandler::executeMethod(const RequestConfig& config, RequestResult& result) {
    try {
        grpc::ClientContext context;
        if (config.timeout.count() > 0) {
            auto deadline = std::chrono::system_clock::now() + std::chrono::milliseconds(config.timeout.count());
            context.set_deadline(deadline);
        }
        std::string method_name = "/" + std::string(m_currentService->full_name()) + "/" + std::string(m_currentMethod->name());

        for (const auto& header : m_authHeaders) {
            context.AddMetadata(header.name, header.value);
        }
        
        for (const auto& header : config.headers) {
            context.AddMetadata(header.name, header.value);
        }
        
        std::unique_ptr<google::protobuf::Message> request(
            m_messageFactory->GetPrototype(m_currentMethod->input_type())->New());
        std::unique_ptr<google::protobuf::Message> response(
            m_messageFactory->GetPrototype(m_currentMethod->output_type())->New());

        const std::string json_request = config.body.empty() ? "{}" : config.body;
        auto status = JsonStringToMessage(json_request, request.get());
        if (!status.ok()) {
            std::string error_msg = "Failed to parse request JSON: ";
            error_msg += status.ToString();
            throw Error(ErrorCode::INVALID_ARGUMENT, error_msg);
        }
        
        std::string binary_request;
        if (!request->SerializeToString(&binary_request)) {
            throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to serialize request");
        }
        
        grpc::Slice slice(binary_request);
        grpc::ByteBuffer request_buffer(&slice, 1);
        grpc::ByteBuffer response_buffer;

        grpc::CompletionQueue cq;
        std::unique_ptr<grpc::ClientAsyncResponseReader<grpc::ByteBuffer>> rpc(
            m_genericStub->PrepareUnaryCall(&context, method_name, request_buffer, &cq));

        rpc->StartCall();
        
        grpc::Status grpc_status;
        rpc->Finish(&response_buffer, &grpc_status, (void*)1);
        
        void* got_tag;
        bool ok = false;
        cq.Next(&got_tag, &ok);
        
        if (grpc_status.ok()) {
            std::string binary_response;
            std::vector<grpc::Slice> slices;
            response_buffer.Dump(&slices);
            for (const auto& s : slices) {
                binary_response.append(reinterpret_cast<const char*>(s.begin()), s.size());
            }
            
            if (!response->ParseFromString(binary_response)) {
                throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to parse response");
            }
            
            std::string response_json;
            status = MessageToJsonString(*response, &response_json);
            if (!status.ok()) {
                throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to convert response to JSON");
            }
            
            result.body = response_json;
            result.statusCode = 200;
        } else {
            result.error = grpc_status.error_message();
            result.statusCode = static_cast<int>(grpc_status.error_code());
            if (grpc_status.error_code() == grpc::StatusCode::DEADLINE_EXCEEDED) {
                throw Error(ErrorCode::TIMEOUT, result.error);
            }
        }
    } catch (const Error& e) {
        throw;
    } catch (const std::exception& e) {
        throw Error(ErrorCode::INTERNAL_ERROR, std::string("gRPC execution failed: ") + e.what());
    }
}

void GrpcHandler::cancel() {
    m_channel.reset();
    m_genericStub.reset();

    createChannel();
}

void GrpcHandler::setAuthMetadata(const QVariantList& headers) {
    m_authHeaders.clear();

    for (const auto& header : headers) {
        QVariantMap headerMap = header.toMap();
        if (headerMap.contains("name") && headerMap.contains("value")) {
            std::string name = std::string(headerMap["name"].toString().toUtf8().constData());
            std::string value = std::string(headerMap["value"].toString().toUtf8().constData());

            m_authHeaders.push_back({name, value});
        }
    }
}

std::future<RequestResult> GrpcHandler::executeAsync(const RequestConfig& config) {
    return std::async(std::launch::async, [this, config]() {
        return execute(config);
    });
}

std::string GrpcHandler::serializeRequest(const std::string& json_request) {
    try {
        auto json_obj = json::parse(json_request);
        
        std::unique_ptr<google::protobuf::Message> request(
            m_messageFactory->GetPrototype(m_currentMethod->input_type())->New()
        );
        
        auto status = JsonStringToMessage(json_obj.dump(), request.get());
        if (!status.ok()) {
            throw Error(ErrorCode::PARSE_ERROR, "Failed to convert JSON to protobuf: " + std::string(status.message()));
        }

        std::string serialized;
        if (!request->SerializeToString(&serialized)) {
            throw Error(ErrorCode::PARSE_ERROR, "Failed to serialize protobuf request");
        }
        return serialized;
    } catch (const json::parse_error& e) {
        throw Error(ErrorCode::PARSE_ERROR, "Failed to parse JSON request: " + std::string(e.what()));
    }
}

std::string GrpcHandler::deserializeResponse(const google::protobuf::Message* response) {
    std::string json_string;
    auto status = MessageToJsonString(*response, &json_string);
    if (!status.ok()) {
        throw Error(ErrorCode::PARSE_ERROR, "Failed to convert response to JSON: " + std::string(status.message()));
    }
    
    try {
        auto json_obj = json::parse(json_string);
        return json_obj.dump(2);
    } catch (const json::parse_error& e) {
        throw Error(ErrorCode::PARSE_ERROR, "Failed to format response JSON: " + std::string(e.what()));
    }
}

GrpcStreamType GrpcHandler::determineStreamType(const google::protobuf::MethodDescriptor* method) const {
    if (!method) {
        return GrpcStreamType::UNARY;
    }
    
    bool client_streaming = method->client_streaming();
    bool server_streaming = method->server_streaming();
    
    if (client_streaming && server_streaming) {
        return GrpcStreamType::BIDIRECTIONAL;
    } else if (client_streaming) {
        return GrpcStreamType::CLIENT_STREAMING;
    } else if (server_streaming) {
        return GrpcStreamType::SERVER_STREAMING;
    } else {
        return GrpcStreamType::UNARY;
    }
}

GrpcStreamType GrpcHandler::getMethodStreamType(const std::string& service, const std::string& method) const {
    const google::protobuf::ServiceDescriptor* service_desc = findService(service);
    if (!service_desc) {
        return GrpcStreamType::UNARY;
    }

    const google::protobuf::MethodDescriptor* method_desc = service_desc->FindMethodByName(method);
    if (!method_desc) {
        return GrpcStreamType::UNARY;
    }

    return determineStreamType(method_desc);
}

QString GrpcHandler::getMethodStreamTypeString(const std::string& service, const std::string& method) const {
    GrpcStreamType type = getMethodStreamType(service, method);
    switch (type) {
        case GrpcStreamType::UNARY:
            return "Unary";
        case GrpcStreamType::SERVER_STREAMING:
            return "Server Streaming";
        case GrpcStreamType::CLIENT_STREAMING:
            return "Client Streaming";
        case GrpcStreamType::BIDIRECTIONAL:
            return "Bidirectional";
        default:
            return "Unary";
    }
}

} // namespace flowdriver 

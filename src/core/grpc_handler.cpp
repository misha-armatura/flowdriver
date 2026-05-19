// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "core/grpc_handler.hpp"
#include "core/error.hpp"
#include <chrono>
#include <thread>
#include <grpcpp/create_channel.h>
#include <grpcpp/impl/rpc_method.h>
#include <google/protobuf/compiler/importer.h>
#include <google/protobuf/dynamic_message.h>
#include <google/protobuf/util/json_util.h>
#include <iostream>
#include <filesystem>
#include <nlohmann/json.hpp>
#include <utility>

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
    , m_streamingCq(std::make_unique<grpc::CompletionQueue>())
{
    m_importer = std::make_unique<google::protobuf::compiler::Importer>(m_sourceTree.get(), m_errorCollector.get());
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
        
        m_currentFile = m_importer->Import(proto_file);
        if (!m_currentFile) {
            throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to import proto file");
        }
    } catch (const std::exception& e) {
        throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to load proto file: " + std::string(e.what()));
    }
}

QStringList GrpcHandler::getAvailableServices() const {
    QStringList services;
    if (m_currentFile) {
        for (int i = 0; i < m_currentFile->service_count(); i++) {
            services.append(QString::fromStdString(std::string(m_currentFile->service(i)->full_name())));
        }
    }
    return services;
}

QStringList GrpcHandler::getServiceMethods(const std::string& service) const {
    QStringList methods;
    if (!m_currentFile) {
        return methods;
    }

    const google::protobuf::ServiceDescriptor* service_desc = m_currentFile->FindServiceByName(service);
    
    if (!service_desc) {
        size_t dot_pos = service.find('.');
        if (dot_pos != std::string::npos) {
            std::string service_name = service.substr(dot_pos + 1);
            service_desc = m_currentFile->FindServiceByName(service_name);
        } else {
            std::string package = std::string(m_currentFile->package());
            if (!package.empty()) {
                std::string full_name = package + "." + service;
                service_desc = m_currentFile->FindServiceByName(full_name);
            }
        }
    }

    if (service_desc) {
        for (int i = 0; i < service_desc->method_count(); i++) {
            auto method = service_desc->method(i);
            methods.append(QString::fromStdString(std::string(method->name())));
        }
    }

    return methods;
}

void GrpcHandler::setService(const std::string& service) {
    if (!m_currentFile) {
        throw Error(ErrorCode::INVALID_ARGUMENT, "No proto file loaded");
    }

    m_currentService = m_currentFile->FindServiceByName(service);
    
    if (!m_currentService) {
        size_t dot_pos = service.find('.');
        if (dot_pos != std::string::npos) {
            std::string service_name = service.substr(dot_pos + 1);
            m_currentService = m_currentFile->FindServiceByName(service_name);
        } else {
            std::string package = std::string(m_currentFile->package());
            if (!package.empty()) {
                std::string full_name = package + "." + service;
                m_currentService = m_currentFile->FindServiceByName(full_name);
            }
        }
    }

    if (!m_currentService) {
        throw Error(ErrorCode::INVALID_ARGUMENT, "Service not found: " + service);
    }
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
    if (!m_currentFile) {
        return GrpcStreamType::UNARY;
    }
    
    const google::protobuf::ServiceDescriptor* service_desc = m_currentFile->FindServiceByName(service);
    if (!service_desc) {
        std::string package(m_currentFile->package());
        if (!package.empty()) {
            std::string full_name = package + "." + service;
            service_desc = m_currentFile->FindServiceByName(full_name);
        }
    }
    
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

void GrpcHandler::startServerStreaming(const RequestConfig& config) {
    if (!m_currentMethod || !m_genericStub) {
        emit streamError("gRPC service or method is not configured");
        return;
    }
    
    if (m_streamingActive.load()) {
        emit streamError("Streaming already active");
        return;
    }
    
    m_clientWritesDone = false;
    m_streamingActive = true;
    m_streamingThread = std::make_unique<std::thread>([this, config]() {
        handleServerStreaming(config);
    });
}

void GrpcHandler::startClientStreaming(const RequestConfig& config) {
    if (!m_currentMethod || !m_genericStub) {
        emit streamError("gRPC service or method is not configured");
        return;
    }
    
    if (m_streamingActive.load()) {
        emit streamError("Streaming already active");
        return;
    }
    
    {
        std::lock_guard lock(m_streamMutex);
        m_clientWritesDone = false;
        std::queue<std::string> empty;
        std::swap(m_pendingStreamMessages, empty);
    }
    m_streamingActive = true;
    m_streamingThread = std::make_unique<std::thread>([this, config]() {
        handleClientStreaming(config);
    });
}

void GrpcHandler::startBidirectionalStreaming(const RequestConfig& config) {
    if (!m_currentMethod || !m_genericStub) {
        emit streamError("gRPC service or method is not configured");
        return;
    }
    
    if (m_streamingActive.load()) {
        emit streamError("Streaming already active");
        return;
    }
    
    {
        std::lock_guard lock(m_streamMutex);
        m_clientWritesDone = false;
        std::queue<std::string> empty;
        std::swap(m_pendingStreamMessages, empty);
    }
    m_streamingActive = true;
    m_streamingThread = std::make_unique<std::thread>([this, config]() {
        handleBidirectionalStreaming(config);
    });
}

void GrpcHandler::sendStreamMessage(const std::string& message) {
    if (!m_streamingActive.load()) {
        emit streamError("No active gRPC stream");
        return;
    }

    {
        std::lock_guard lock(m_streamMutex);
        m_pendingStreamMessages.push(message.empty() ? "{}" : message);
    }
    m_streamCv.notify_one();
}

void GrpcHandler::finishClientStream() {
    {
        std::lock_guard lock(m_streamMutex);
        m_clientWritesDone = true;
    }
    m_streamCv.notify_one();
}

void GrpcHandler::cancelStream() {
    m_streamingActive = false;
    {
        std::lock_guard lock(m_streamMutex);
        m_clientWritesDone = true;
    }
    m_streamCv.notify_all();
    
    if (m_streamingThread && m_streamingThread->joinable()) {
        m_streamingThread->join();
    }
    
    m_asyncReader.reset();
    m_asyncWriter.reset();
    m_asyncBidi.reset();
    
    emit streamFinished();
}

void GrpcHandler::handleServerStreaming(const RequestConfig& config) {
    try {
        grpc::ClientContext context;
        if (config.timeout.count() > 0) {
            context.set_deadline(std::chrono::system_clock::now() + config.timeout);
        }
        for (const auto& header : m_authHeaders) {
            context.AddMetadata(header.name, header.value);
        }
        for (const auto& header : config.headers) {
            context.AddMetadata(header.name, header.value);
        }

        grpc::CompletionQueue cq;
        const std::string path = methodPath();
        const grpc::internal::RpcMethod method(path.c_str(), nullptr,
                                              grpc::internal::RpcMethod::SERVER_STREAMING);
        grpc::ByteBuffer request = byteBufferFromJson(config.body.empty() ? "{}" : config.body);
        std::unique_ptr<grpc::ClientAsyncReader<grpc::ByteBuffer>> stream(
            grpc::internal::ClientAsyncReaderFactory<grpc::ByteBuffer>::Create(
                m_channel.get(), &cq, method, &context, request, false, nullptr));
        grpc::Status status;
        bool ok = false;

        stream->StartCall(reinterpret_cast<void*>(1));
        if (!waitForStreamTag(cq, reinterpret_cast<void*>(1), &ok) || !ok) {
            throw Error(ErrorCode::INTERNAL_ERROR, "Failed to start gRPC stream");
        }

        while (m_streamingActive.load()) {
            grpc::ByteBuffer response;
            stream->Read(&response, reinterpret_cast<void*>(2));
            if (!waitForStreamTag(cq, reinterpret_cast<void*>(2), &ok) || !ok) {
                break;
            }
            emit streamMessageReceived(jsonFromByteBuffer(response));
        }

        stream->Finish(&status, reinterpret_cast<void*>(3));
        if (waitForStreamTag(cq, reinterpret_cast<void*>(3), &ok) && !status.ok()) {
            emit streamError(QString::fromStdString(status.error_message()));
        }
    } catch (const std::exception& e) {
        emit streamError(QString::fromUtf8(e.what()));
    }

    m_streamingActive = false;
    emit streamFinished();
}

void GrpcHandler::handleClientStreaming(const RequestConfig& config) {
    try {
        grpc::ClientContext context;
        if (config.timeout.count() > 0) {
            context.set_deadline(std::chrono::system_clock::now() + config.timeout);
        }
        for (const auto& header : m_authHeaders) {
            context.AddMetadata(header.name, header.value);
        }

        grpc::CompletionQueue cq;
        const std::string path = methodPath();
        const grpc::internal::RpcMethod method(path.c_str(), nullptr,
                                              grpc::internal::RpcMethod::CLIENT_STREAMING);
        grpc::ByteBuffer response;
        std::unique_ptr<grpc::ClientAsyncWriter<grpc::ByteBuffer>> stream(
            grpc::internal::ClientAsyncWriterFactory<grpc::ByteBuffer>::Create(
                m_channel.get(), &cq, method, &context, &response, false, nullptr));
        grpc::Status status;
        bool ok = false;

        stream->StartCall(reinterpret_cast<void*>(1));
        if (!waitForStreamTag(cq, reinterpret_cast<void*>(1), &ok) || !ok) {
            throw Error(ErrorCode::INTERNAL_ERROR, "Failed to start gRPC stream");
        }

        while (m_streamingActive.load()) {
            std::string next_message;
            {
                std::unique_lock lock(m_streamMutex);
                m_streamCv.wait(lock, [this] {
                    return !m_pendingStreamMessages.empty() || m_clientWritesDone || !m_streamingActive.load();
                });

                if (!m_streamingActive.load()) {
                    break;
                }
                if (m_pendingStreamMessages.empty() && m_clientWritesDone) {
                    break;
                }
                next_message = std::move(m_pendingStreamMessages.front());
                m_pendingStreamMessages.pop();
            }

            grpc::ByteBuffer request = byteBufferFromJson(next_message);
            stream->Write(request, reinterpret_cast<void*>(2));
            if (!waitForStreamTag(cq, reinterpret_cast<void*>(2), &ok) || !ok) {
                throw Error(ErrorCode::INTERNAL_ERROR, "Failed to write stream message");
            }
        }

        stream->WritesDone(reinterpret_cast<void*>(3));
        waitForStreamTag(cq, reinterpret_cast<void*>(3), &ok);

        stream->Finish(&status, reinterpret_cast<void*>(4));
        if (waitForStreamTag(cq, reinterpret_cast<void*>(4), &ok) && status.ok()) {
            emit streamMessageReceived(jsonFromByteBuffer(response));
        } else if (!status.ok()) {
            emit streamError(QString::fromStdString(status.error_message()));
        }
    } catch (const std::exception& e) {
        emit streamError(QString::fromUtf8(e.what()));
    }

    m_streamingActive = false;
    emit streamFinished();
}

void GrpcHandler::handleBidirectionalStreaming(const RequestConfig& config) {
    try {
        grpc::ClientContext context;
        if (config.timeout.count() > 0) {
            context.set_deadline(std::chrono::system_clock::now() + config.timeout);
        }
        for (const auto& header : m_authHeaders) {
            context.AddMetadata(header.name, header.value);
        }

        grpc::CompletionQueue cq;
        auto stream = m_genericStub->PrepareCall(&context, methodPath(), &cq);
        grpc::Status status;
        bool ok = false;

        stream->StartCall(reinterpret_cast<void*>(1));
        if (!waitForStreamTag(cq, reinterpret_cast<void*>(1), &ok) || !ok) {
            throw Error(ErrorCode::INTERNAL_ERROR, "Failed to start gRPC stream");
        }

        while (m_streamingActive.load()) {
            std::string next_message;
            {
                std::unique_lock lock(m_streamMutex);
                m_streamCv.wait(lock, [this] {
                    return !m_pendingStreamMessages.empty() || m_clientWritesDone || !m_streamingActive.load();
                });

                if (!m_streamingActive.load()) {
                    break;
                }
                if (m_pendingStreamMessages.empty() && m_clientWritesDone) {
                    break;
                }
                next_message = std::move(m_pendingStreamMessages.front());
                m_pendingStreamMessages.pop();
            }

            grpc::ByteBuffer request = byteBufferFromJson(next_message);
            stream->Write(request, reinterpret_cast<void*>(2));
            if (!waitForStreamTag(cq, reinterpret_cast<void*>(2), &ok) || !ok) {
                throw Error(ErrorCode::INTERNAL_ERROR, "Failed to write stream message");
            }

            grpc::ByteBuffer response;
            stream->Read(&response, reinterpret_cast<void*>(3));
            if (waitForStreamTag(cq, reinterpret_cast<void*>(3), &ok) && ok) {
                emit streamMessageReceived(jsonFromByteBuffer(response));
            }
        }

        stream->WritesDone(reinterpret_cast<void*>(4));
        waitForStreamTag(cq, reinterpret_cast<void*>(4), &ok);
        stream->Finish(&status, reinterpret_cast<void*>(5));
        if (waitForStreamTag(cq, reinterpret_cast<void*>(5), &ok) && !status.ok()) {
            emit streamError(QString::fromStdString(status.error_message()));
        }
    } catch (const std::exception& e) {
        emit streamError(QString::fromUtf8(e.what()));
    }

    m_streamingActive = false;
    emit streamFinished();
}

bool GrpcHandler::waitForStreamTag(grpc::CompletionQueue& cq, void* expected_tag, bool* operation_ok) {
    void* got_tag = nullptr;
    bool ok = false;
    if (!cq.Next(&got_tag, &ok)) {
        return false;
    }
    if (operation_ok) {
        *operation_ok = ok;
    }
    return got_tag == expected_tag;
}

std::string GrpcHandler::methodPath() const {
    if (!m_currentService || !m_currentMethod) {
        throw Error(ErrorCode::INVALID_STATE, "No gRPC service or method selected");
    }
    return "/" + std::string(m_currentService->full_name()) + "/" + std::string(m_currentMethod->name());
}

grpc::ByteBuffer GrpcHandler::byteBufferFromJson(const std::string& json_request) {
    std::unique_ptr<google::protobuf::Message> request(
        m_messageFactory->GetPrototype(m_currentMethod->input_type())->New());
    auto status = JsonStringToMessage(json_request.empty() ? "{}" : json_request, request.get());
    if (!status.ok()) {
        throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to parse stream JSON: " + status.ToString());
    }

    std::string binary_request;
    if (!request->SerializeToString(&binary_request)) {
        throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to serialize stream request");
    }

    grpc::Slice slice(binary_request);
    return grpc::ByteBuffer(&slice, 1);
}

QString GrpcHandler::jsonFromByteBuffer(const grpc::ByteBuffer& buffer) {
    std::string binary_response;
    std::vector<grpc::Slice> slices;
    buffer.Dump(&slices);
    for (const auto& slice : slices) {
        binary_response.append(reinterpret_cast<const char*>(slice.begin()), slice.size());
    }

    std::unique_ptr<google::protobuf::Message> response(
        m_messageFactory->GetPrototype(m_currentMethod->output_type())->New());
    if (!response->ParseFromString(binary_response)) {
        throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to parse stream response");
    }

    std::string response_json;
    auto status = MessageToJsonString(*response, &response_json);
    if (!status.ok()) {
        throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to convert stream response to JSON");
    }
    return QString::fromStdString(response_json);
}

} // namespace flowdriver 

#include "core/grpc_handler.hpp"
#include "core/error.hpp"
#include <chrono>
#include <thread>
#include <grpcpp/create_channel.h>
#include <google/protobuf/compiler/importer.h>
#include <google/protobuf/dynamic_message.h>
#include <google/protobuf/util/json_util.h>
#include <QDebug>
#include <filesystem>
#include <nlohmann/json.hpp>

// Compatibility helper for different protobuf versions
namespace {
    // Use the util API for system libs compatibility
    inline auto JsonStringToMessage(const std::string& json_string, google::protobuf::Message* message) {
        return google::protobuf::util::JsonStringToMessage(json_string, message);
    }
    
    inline auto MessageToJsonString(const google::protobuf::Message& message, std::string* json_string) {
        google::protobuf::util::JsonPrintOptions options;
        options.add_whitespace = true;
        // Note: always_print_fields_with_no_presence not available in older protobuf versions
        return google::protobuf::util::MessageToJsonString(message, json_string, options);
    }
}

namespace flowdriver {

using json = nlohmann::json;

void GrpcHandler::ErrorCollector::AddError(const std::string& filename, int line, int column, const std::string& message) {
    qDebug() << "Proto Error:" 
             << QString::fromStdString(filename)
             << "line" << line 
             << "column" << column 
             << QString::fromStdString(message);
}

void GrpcHandler::ErrorCollector::RecordError(absl::string_view filename, int line, int column, absl::string_view message) {
    qDebug() << "Proto Error:" 
             << QString::fromUtf8(filename.data(), static_cast<int>(filename.size()))
             << "line" << line 
             << "column" << column 
             << QString::fromUtf8(message.data(), static_cast<int>(message.size()));
}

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
    // Cancel any active streaming
    if (m_streamingActive.load()) {
        cancelStream();
    }
}

void GrpcHandler::loadProtoFile(const std::string& path) {
    try {
        std::filesystem::path proto_path(path);
        auto proto_dir = proto_path.parent_path().string();
        auto proto_file = proto_path.filename().string();
        
        // Reset and reconfigure source tree
        m_sourceTree = std::make_unique<google::protobuf::compiler::DiskSourceTree>();
        m_sourceTree->MapPath("", proto_dir);
        
        m_importer = std::make_unique<google::protobuf::compiler::Importer>(m_sourceTree.get(), m_errorCollector.get());
        
        m_currentFile = m_importer->Import(proto_file);
        if (!m_currentFile) {
            throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to import proto file");
        }

        qDebug() << "Loaded proto file:" << QString::fromStdString(proto_file);
        qDebug() << "Package name:" << QString::fromStdString(std::string(m_currentFile->package()));
        qDebug() << "Number of services:" << m_currentFile->service_count();
        
        for (int i = 0; i < m_currentFile->service_count(); i++) {
            auto service = m_currentFile->service(i);
            qDebug() << "Service" << i << ":"
                     << "name=" << QString::fromStdString(std::string(service->name()))
                     << "full_name=" << QString::fromStdString(std::string(service->full_name()));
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
    qDebug() << "Available services:" << services;
    return services;
}

QStringList GrpcHandler::getServiceMethods(const std::string& service) const {
    QStringList methods;
    if (!m_currentFile) {
        return methods;
    }
    
    qDebug() << "Looking for service methods:" << QString::fromStdString(service);
    
    // First try the service name as-is
    const google::protobuf::ServiceDescriptor* service_desc = m_currentFile->FindServiceByName(service);
    
    if (!service_desc) {
        // If service contains dot, try without package name
        size_t dot_pos = service.find('.');
        if (dot_pos != std::string::npos) {
            std::string service_name = service.substr(dot_pos + 1);
            qDebug() << "Trying without package name:" << QString::fromStdString(service_name);
            service_desc = m_currentFile->FindServiceByName(service_name);
        } else {
            // If no dot and no service found, try with package name
            std::string package = std::string(m_currentFile->package());
            if (!package.empty()) {
                std::string full_name = package + "." + service;
                qDebug() << "Trying with package name:" << QString::fromStdString(full_name);
                service_desc = m_currentFile->FindServiceByName(full_name);
            }
        }
    }
    
    if (service_desc) {
        qDebug() << "Found service descriptor with" << service_desc->method_count() << "methods";
        for (int i = 0; i < service_desc->method_count(); i++) {
            auto method = service_desc->method(i);
            qDebug() << "Adding method:" << QString::fromStdString(std::string(method->name()));
            methods.append(QString::fromStdString(std::string(method->name())));
        }
    } else {
        qDebug() << "Service descriptor not found for:" << QString::fromStdString(service);
    }
    
    qDebug() << "Methods for service" << QString::fromStdString(service) << ":" << methods;
    return methods;
}

void GrpcHandler::setService(const std::string& service) {
    if (!m_currentFile) {
        throw Error(ErrorCode::INVALID_ARGUMENT, "No proto file loaded");
    }
    
    qDebug() << "Looking for service:" << QString::fromStdString(service);
    
    // First try the service name as-is
    m_currentService = m_currentFile->FindServiceByName(service);
    
    if (!m_currentService) {
        // If service contains dot, try without package name
        size_t dot_pos = service.find('.');
        if (dot_pos != std::string::npos) {
            std::string service_name = service.substr(dot_pos + 1);
            m_currentService = m_currentFile->FindServiceByName(service_name);
        } else {
            // If no dot and no service found, try with package name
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
    
    qDebug() << "Found service with" << m_currentService->method_count() << "methods";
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
        // Validation and deadline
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
        qDebug() << "GrpcHandler error:" << QString::fromStdString(e.what());
        throw;
    } catch (const std::exception& e) {
        qDebug() << "Unexpected error in GrpcHandler:" << e.what();
        throw Error(ErrorCode::INTERNAL_ERROR, std::string("gRPC execution failed: ") + e.what());
    }
}

void GrpcHandler::executeMethod(const RequestConfig& config, RequestResult& result) {
    try {
        grpc::ClientContext context;
        // Apply deadline from RequestConfig.timeout
        if (config.timeout.count() > 0) {
            auto deadline = std::chrono::system_clock::now() + std::chrono::milliseconds(config.timeout.count());
            context.set_deadline(deadline);
        }
        std::string method_name = "/" + std::string(m_currentService->full_name()) + "/" + std::string(m_currentMethod->name());
        
        qDebug() << "Executing gRPC method:" << QString::fromStdString(method_name);
        
        for (const auto& header : m_authHeaders) {
            context.AddMetadata(header.name, header.value);
            qDebug() << "Using auth header:" << QString::fromStdString(header.name)
                     << "=" << QString::fromStdString(header.value);
        }
        
        for (const auto& header : config.headers) {
            context.AddMetadata(header.name, header.value);
        }
        
        // Create request message
        auto request = m_messageFactory->GetPrototype(m_currentMethod->input_type())->New();
        auto response = m_messageFactory->GetPrototype(m_currentMethod->output_type())->New();
        
        // Parse request JSON
        std::string json_request = config.body.empty() ? "{}" : config.body; // Use empty object if no body
        auto status = JsonStringToMessage(json_request, request);
        if (!status.ok()) {
            std::string error_msg = "Failed to parse request JSON: ";
            error_msg += status.ToString();
            qDebug() << "JSON parsing error:" << QString::fromStdString(error_msg);
            throw Error(ErrorCode::INVALID_ARGUMENT, error_msg);
        }
        
        std::string binary_request;
        if (!request->SerializeToString(&binary_request)) {
            throw Error(ErrorCode::INVALID_ARGUMENT, "Failed to serialize request");
        }
        
        // Create gRPC byte buffer from serialized request
        grpc::Slice slice(binary_request);
        grpc::ByteBuffer request_buffer(&slice, 1);
        grpc::ByteBuffer response_buffer;
        
        // Create completion queue for async operations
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
        
        delete request;
        delete response;
    } catch (const Error& e) {
        qDebug() << "GrpcHandler error:" << QString::fromStdString(e.what());
        throw;
    } catch (const std::exception& e) {
        qDebug() << "Unexpected error in GrpcHandler:" << e.what();
        throw Error(ErrorCode::INTERNAL_ERROR, std::string("gRPC execution failed: ") + e.what());
    }
}

void GrpcHandler::cancel() {
    // Cancel any ongoing gRPC calls by creating a new channel
    // This effectively interrupts any in-progress calls
    qDebug() << "Cancelling gRPC requests";
    
    m_channel.reset();
    m_genericStub.reset();
    
    createChannel();
}

void GrpcHandler::setAuthMetadata(const QVariantList& headers) {
    qDebug() << "Setting gRPC auth metadata with" << headers.size() << "headers";

    m_authHeaders.clear();
    
    for (const auto& header : headers) {
        QVariantMap headerMap = header.toMap();
        if (headerMap.contains("name") && headerMap.contains("value")) {
            std::string name = headerMap["name"].toString().toStdString();
            std::string value = headerMap["value"].toString().toStdString();
            
            m_authHeaders.push_back({name, value});
            qDebug() << "Added auth header:" << QString::fromStdString(name)
                     << "=" << QString::fromStdString(value);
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
        
        // Convert JSON to protobuf
        auto status = JsonStringToMessage(json_obj.dump(), request.get());
        if (!status.ok()) {
            throw Error(ErrorCode::PARSE_ERROR, "Failed to convert JSON to protobuf: " + std::string(status.message()));
        }
        
        // Serialize to protobuf format
        std::string serialized;
        request->SerializeToString(&serialized);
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
        // Parse and re-serialize to ensure proper formatting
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
    
    // Find service descriptor
    const google::protobuf::ServiceDescriptor* service_desc = m_currentFile->FindServiceByName(service);
    if (!service_desc) {
        // Try with package name
        std::string package(m_currentFile->package());
        if (!package.empty()) {
            std::string full_name = package + "." + service;
            service_desc = m_currentFile->FindServiceByName(full_name);
        }
    }
    
    if (!service_desc) {
        return GrpcStreamType::UNARY;
    }
    
    // Find method descriptor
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
            return "🔄 Unary";
        case GrpcStreamType::SERVER_STREAMING:
            return "📥 Server Streaming";
        case GrpcStreamType::CLIENT_STREAMING:
            return "📤 Client Streaming";
        case GrpcStreamType::BIDIRECTIONAL:
            return "🔄 Bidirectional";
        default:
            return "🔄 Unary";
    }
}

void GrpcHandler::startServerStreaming(const RequestConfig& config) {
    if (!m_currentMethod || !m_genericStub) {
        emit streamError("No method or stub configured");
        return;
    }
    
    if (m_streamingActive.load()) {
        emit streamError("Streaming already active");
        return;
    }
    
    m_streamingActive = true;
    m_streamingThread = std::make_unique<std::thread>([this, config]() {
        handleServerStreaming(config);
    });
}

void GrpcHandler::startClientStreaming(const RequestConfig& config) {
    if (!m_currentMethod || !m_genericStub) {
        emit streamError("No method or stub configured");
        return;
    }
    
    if (m_streamingActive.load()) {
        emit streamError("Streaming already active");
        return;
    }
    
    m_streamingActive = true;
    m_streamingThread = std::make_unique<std::thread>([this, config]() {
        handleClientStreaming(config);
    });
}

void GrpcHandler::startBidirectionalStreaming(const RequestConfig& config) {
    if (!m_currentMethod || !m_genericStub) {
        emit streamError("No method or stub configured");
        return;
    }
    
    if (m_streamingActive.load()) {
        emit streamError("Streaming already active");
        return;
    }
    
    m_streamingActive = true;
    m_streamingThread = std::make_unique<std::thread>([this, config]() {
        handleBidirectionalStreaming(config);
    });
}

void GrpcHandler::sendStreamMessage(const std::string& message) {
    // TODO: Implement stream message sending
    emit streamError("Stream message sending not yet implemented for GenericStub");
}

void GrpcHandler::finishClientStream() {
    // TODO: Implement client stream finishing
    emit streamError("Client stream finishing not yet implemented for GenericStub");
}

void GrpcHandler::cancelStream() {
    m_streamingActive = false;
    
    if (m_streamingThread && m_streamingThread->joinable()) {
        m_streamingThread->join();
    }
    
    m_asyncReader.reset();
    m_asyncWriter.reset();
    m_asyncBidi.reset();
    
    emit streamFinished();
}

void GrpcHandler::handleServerStreaming(const RequestConfig& config) {
    // TODO: Implement server streaming with GenericStub
    // Note: GenericStub doesn't directly support streaming, this requires
    // a more complex implementation with typed stubs or custom protobuf handling
    emit streamError("Server streaming not yet implemented for GenericStub");
    m_streamingActive = false;
    emit streamFinished();
}

void GrpcHandler::handleClientStreaming(const RequestConfig& config) {
    // TODO: Implement client streaming with GenericStub
    emit streamError("Client streaming not yet implemented for GenericStub");
    m_streamingActive = false;
    emit streamFinished();
}

void GrpcHandler::handleBidirectionalStreaming(const RequestConfig& config) {
    // TODO: Implement bidirectional streaming with GenericStub
    emit streamError("Bidirectional streaming not yet implemented for GenericStub");
    m_streamingActive = false;
    emit streamFinished();
}

} // namespace flowdriver 

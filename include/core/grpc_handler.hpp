// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include "core/protocol_handler.hpp"
#include <QVariantList>
#include <grpcpp/grpcpp.h>
#include <grpcpp/generic/generic_stub.h>
#include <grpcpp/support/async_stream.h>
#include <grpcpp/support/async_unary_call.h>
#include <google/protobuf/compiler/importer.h>
#include <google/protobuf/dynamic_message.h>
#include <google/protobuf/util/json_util.h>
#include <absl/strings/string_view.h>
#include <memory>
#include <unordered_map>
#include <future>
#include <thread>
#include <atomic>

namespace flowdriver {

/**
 * @brief gRPC method streaming types
 */
enum class GrpcStreamType {
    UNARY,              // Traditional request-response
    SERVER_STREAMING,   // Server sends multiple responses
    CLIENT_STREAMING,   // Client sends multiple requests
    BIDIRECTIONAL       // Both sides stream
};

/**
 * @brief Handler for gRPC protocol communications
 */
class GrpcHandler final : public ProtocolHandler {
    Q_OBJECT
public:
    explicit GrpcHandler(QObject* parent = nullptr);
    ~GrpcHandler() override;

    // Load proto file dynamically
    void loadProtoFile(const std::string& path);
    
    // Get available services and methods
    QStringList getAvailableServices() const;
    QStringList getServiceMethods(const std::string& service) const;
    
    // Get method information
    GrpcStreamType getMethodStreamType(const std::string& service, const std::string& method) const;
    QString getMethodStreamTypeString(const std::string& service, const std::string& method) const;
    
    // Set current service and method
    void setService(const std::string& service);
    void setMethod(const std::string& method);
    
    // Configure endpoint
    void setEndpoint(const std::string& endpoint);
    void setUseSSL(bool use_ssl);
     // Configure SSL credentials (PEM contents). Empty strings will be ignored.
     void setSslCredentials(const std::string& root_cert_pem,
                            const std::string& client_cert_pem,
                            const std::string& client_key_pem);
    
    // Set auth metadata
    void setAuthMetadata(const QVariantList& headers);

    // ProtocolHandler interface
    RequestResult execute(const RequestConfig& config) override;
    void cancel() override;
    std::future<RequestResult> executeAsync(const RequestConfig& config) override;
    void validateConfig(const RequestConfig& config) override { /* validated in execute */ }
    
    // Streaming interfaces
    void startServerStreaming(const RequestConfig& config);
    void startClientStreaming(const RequestConfig& config);
    void startBidirectionalStreaming(const RequestConfig& config);
    void sendStreamMessage(const std::string& message);
    void finishClientStream();
    void cancelStream();

signals:
    void streamMessageReceived(const QString& message);
    void streamFinished();
    void streamError(const QString& error);

private:
    class ErrorCollector : public google::protobuf::compiler::MultiFileErrorCollector {
    public:
        void AddError(const std::string& filename, int line, int column,
                      const std::string& message);
        void RecordError(absl::string_view filename, int line, int column,
                         absl::string_view message);
    };

    // Proto file handling
    std::unique_ptr<google::protobuf::compiler::DiskSourceTree> m_sourceTree;
    std::unique_ptr<ErrorCollector> m_errorCollector;
    std::unique_ptr<google::protobuf::compiler::Importer> m_importer;
    std::unique_ptr<google::protobuf::DynamicMessageFactory> m_messageFactory;
    
    // Service and method info
    const google::protobuf::FileDescriptor* m_currentFile{nullptr};
    const google::protobuf::ServiceDescriptor* m_currentService{nullptr};
    const google::protobuf::MethodDescriptor* m_currentMethod{nullptr};
    
    // Channel configuration
    std::string m_endpoint{"localhost:50051"};
    bool m_useSsl{false};
    std::shared_ptr<grpc::Channel> m_channel;
    std::unique_ptr<grpc::GenericStub> m_genericStub;
     // SSL credential material (PEM). Optional.
     std::string m_rootCertPem;
     std::string m_clientCertPem;
     std::string m_clientKeyPem;
    
    // Service method cache
    std::unordered_map<std::string, std::vector<std::string>> m_serviceMethods;
    
    // Auth headers for gRPC metadata
    std::vector<Header> m_authHeaders;
    
    // Streaming state
    std::atomic<bool> m_streamingActive{false};
    std::unique_ptr<grpc::CompletionQueue> m_streamingCq;
    std::unique_ptr<std::thread> m_streamingThread;
    
    // Streaming readers/writers (using async approach for GenericStub)
    std::unique_ptr<grpc::ClientAsyncResponseReader<grpc::ByteBuffer>> m_asyncReader;
    std::unique_ptr<grpc::ClientAsyncWriter<grpc::ByteBuffer>> m_asyncWriter;
    std::unique_ptr<grpc::ClientAsyncReaderWriter<grpc::ByteBuffer, grpc::ByteBuffer>> m_asyncBidi;
    
    // Helper methods
    void createChannel();
    void executeMethod(const RequestConfig& config, RequestResult& result);
    
    // Streaming helper methods
    void handleServerStreaming(const RequestConfig& config);
    void handleClientStreaming(const RequestConfig& config);
    void handleBidirectionalStreaming(const RequestConfig& config);
    void streamingEventLoop();
    
    GrpcStreamType determineStreamType(const google::protobuf::MethodDescriptor* method) const;

    std::string serializeRequest(const std::string& json_request);
    std::string deserializeResponse(const google::protobuf::Message* response);
};

} // namespace flowdriver 

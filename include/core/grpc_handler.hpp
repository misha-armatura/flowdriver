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
#include <google/protobuf/descriptor.pb.h>
#include <google/protobuf/dynamic_message.h>
#include <google/protobuf/util/json_util.h>
#include <absl/strings/string_view.h>
#include <memory>
#include <unordered_map>
#include <future>
#include <thread>
#include <atomic>
#include <condition_variable>
#include <mutex>
#include <queue>

namespace flowdriver {

enum class GrpcStreamType {
    UNARY,
    SERVER_STREAMING,
    CLIENT_STREAMING,
    BIDIRECTIONAL
};

class GrpcHandler final : public ProtocolHandler {
    Q_OBJECT
public:
    explicit GrpcHandler(QObject* parent = nullptr);
    ~GrpcHandler() override;

    void loadProtoFile(const std::string& path);
    void loadServerReflection();
    QStringList getAvailableServices() const;
    QStringList getServiceMethods(const std::string& service) const;
    GrpcStreamType getMethodStreamType(const std::string& service, const std::string& method) const;
    QString getMethodStreamTypeString(const std::string& service, const std::string& method) const;
    void setService(const std::string& service);
    void setMethod(const std::string& method);
    void setEndpoint(const std::string& endpoint);
    void setUseSSL(bool use_ssl);
    void setSslCredentials(const std::string& root_cert_pem,
                           const std::string& client_cert_pem,
                           const std::string& client_key_pem);
    void setAuthMetadata(const QVariantList& headers);

    RequestResult execute(const RequestConfig& config) override;
    void cancel() override;
    std::future<RequestResult> executeAsync(const RequestConfig& config) override;
    void validateConfig(const RequestConfig&) override {}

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

    std::unique_ptr<google::protobuf::compiler::DiskSourceTree> m_sourceTree;
    std::unique_ptr<ErrorCollector> m_errorCollector;
    std::unique_ptr<google::protobuf::compiler::Importer> m_importer;
    std::unique_ptr<google::protobuf::DynamicMessageFactory> m_messageFactory;
    std::unique_ptr<google::protobuf::DescriptorPool> m_reflectionPool;

    const google::protobuf::DescriptorPool* m_descriptorPool{nullptr};
    const google::protobuf::FileDescriptor* m_currentFile{nullptr};
    const google::protobuf::ServiceDescriptor* m_currentService{nullptr};
    const google::protobuf::MethodDescriptor* m_currentMethod{nullptr};

    std::string m_endpoint{"localhost:50051"};
    bool m_useSsl{false};
    std::shared_ptr<grpc::Channel> m_channel;
    std::unique_ptr<grpc::GenericStub> m_genericStub;
    std::string m_rootCertPem;
    std::string m_clientCertPem;
    std::string m_clientKeyPem;

    std::unordered_map<std::string, std::vector<std::string>> m_serviceMethods;
    std::vector<std::string> m_reflectedServices;
    std::vector<Header> m_authHeaders;

    std::atomic<bool> m_streamingActive{false};
    std::unique_ptr<grpc::CompletionQueue> m_streamingCq;
    std::unique_ptr<std::thread> m_streamingThread;
    std::mutex m_streamMutex;
    std::condition_variable m_streamCv;
    std::queue<std::string> m_pendingStreamMessages;
    bool m_clientWritesDone{false};

    std::unique_ptr<grpc::ClientAsyncResponseReader<grpc::ByteBuffer>> m_asyncReader;
    std::unique_ptr<grpc::ClientAsyncWriter<grpc::ByteBuffer>> m_asyncWriter;
    std::unique_ptr<grpc::ClientAsyncReaderWriter<grpc::ByteBuffer, grpc::ByteBuffer>> m_asyncBidi;

    void createChannel();
    const google::protobuf::ServiceDescriptor* findService(const std::string& service) const;
    void resetDescriptorState(const google::protobuf::DescriptorPool* pool);
    void executeMethod(const RequestConfig& config, RequestResult& result);
    void handleServerStreaming(const RequestConfig& config);
    void handleClientStreaming(const RequestConfig& config);
    void handleBidirectionalStreaming(const RequestConfig& config);
    void streamingEventLoop();
    bool waitForStreamTag(grpc::CompletionQueue& cq, void* expected_tag, bool* operation_ok);
    std::string methodPath() const;
    grpc::ByteBuffer byteBufferFromJson(const std::string& json_request);
    QString jsonFromByteBuffer(const grpc::ByteBuffer& buffer);
    
    GrpcStreamType determineStreamType(const google::protobuf::MethodDescriptor* method) const;

    std::string serializeRequest(const std::string& json_request);
    std::string deserializeResponse(const google::protobuf::Message* response);
};

} // namespace flowdriver 

// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "core/grpc_handler.hpp"
#include "core/error.hpp"
#include <chrono>
#include <grpcpp/impl/rpc_method.h>
#include <google/protobuf/util/json_util.h>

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

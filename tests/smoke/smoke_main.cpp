// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "core/grpc_handler.hpp"
#include "core/rest_handler.hpp"
#include "core/websocket_handler.hpp"
#include "core/zeromq_handler.hpp"
#include "flowdriver.grpc.pb.h"
#include "flowdriver.pb.h"

#include <QCoreApplication>
#include <QEventLoop>

#include <boost/asio.hpp>
#include <boost/beast/core.hpp>
#include <boost/beast/http.hpp>
#include <boost/beast/websocket.hpp>

#include <grpcpp/grpcpp.h>
#include <grpcpp/server.h>
#include <grpcpp/server_builder.h>

#include <chrono>
#include <future>
#include <iostream>
#include <stdexcept>
#include <string>
#include <thread>
#include <utility>
#include <vector>

namespace {

namespace beast = boost::beast;
namespace http = beast::http;
namespace websocket = beast::websocket;
namespace net = boost::asio;
using tcp = net::ip::tcp;

void expect(bool condition, const std::string& message) {
    if (!condition) {
        throw std::runtime_error(message);
    }
}

template <typename T>
bool wait_for_future_with_events(std::future<T>& future,
                                 std::chrono::milliseconds timeout) {
    const auto deadline = std::chrono::steady_clock::now() + timeout;
    while (std::chrono::steady_clock::now() < deadline) {
        if (future.wait_for(std::chrono::milliseconds(0)) == std::future_status::ready) {
            return true;
        }
        QCoreApplication::processEvents(QEventLoop::AllEvents, 10);
        std::this_thread::sleep_for(std::chrono::milliseconds(10));
    }
    return future.wait_for(std::chrono::milliseconds(0)) == std::future_status::ready;
}

class RestSmokeServer {
public:
    RestSmokeServer()
        : m_ioc()
        , m_acceptor(m_ioc, tcp::endpoint(net::ip::make_address("127.0.0.1"), 0))
        , m_worker([this] { run(); }) {}

    ~RestSmokeServer() {
        boost::system::error_code ec;
        m_acceptor.close(ec);
        m_ioc.stop();
        if (m_worker.joinable()) {
            m_worker.join();
        }
    }

    unsigned short port() const {
        return m_acceptor.local_endpoint().port();
    }

private:
    void run() {
        try {
            tcp::socket socket(m_ioc);
            m_acceptor.accept(socket);

            beast::flat_buffer buffer;
            http::request<http::string_body> req;
            http::read(socket, buffer, req);

            http::response<http::string_body> res{http::status::ok, req.version()};
            res.set(http::field::content_type, "application/json");
            res.body() = R"({"result":"rest-ok"})";
            res.prepare_payload();
            http::write(socket, res);

            boost::system::error_code ec;
            socket.shutdown(tcp::socket::shutdown_both, ec);
        } catch (const std::exception&) {
            // Best-effort test server cleanup.
        }
    }

    net::io_context m_ioc;
    tcp::acceptor m_acceptor;
    std::thread m_worker;
};

class WebSocketSmokeServer {
public:
    WebSocketSmokeServer()
        : m_ioc()
        , m_acceptor(m_ioc, tcp::endpoint(net::ip::make_address("127.0.0.1"), 0))
        , m_worker([this] { run(); }) {}

    ~WebSocketSmokeServer() {
        boost::system::error_code ec;
        m_acceptor.close(ec);
        m_ioc.stop();
        if (m_worker.joinable()) {
            m_worker.join();
        }
    }

    unsigned short port() const {
        return m_acceptor.local_endpoint().port();
    }

private:
    void run() {
        try {
            tcp::socket socket(m_ioc);
            m_acceptor.accept(socket);

            websocket::stream<tcp::socket> ws(std::move(socket));
            ws.accept();

            beast::flat_buffer buffer;
            ws.read(buffer);
            ws.text(ws.got_text());
            ws.write(buffer.data());
            ws.close(websocket::close_code::normal);
        } catch (const std::exception&) {
            // Best-effort test server cleanup.
        }
    }

    net::io_context m_ioc;
    tcp::acceptor m_acceptor;
    std::thread m_worker;
};

class SmokeFlowDriverService final : public flowdriver::FlowDriver::Service {
public:
    grpc::Status ExecuteRequest(grpc::ServerContext*,
                                const flowdriver::RequestConfigProto* request,
                                flowdriver::RequestResultProto* response) override {
        response->set_status_code(200);
        response->set_body("grpc-ok:" + request->method());
        response->set_latency_ms(1);
        (*response->mutable_headers())["x-smoke"] = "1";
        return grpc::Status::OK;
    }

    grpc::Status StreamBenchmark(grpc::ServerContext*,
                                 const flowdriver::BenchmarkConfigProto* request,
                                 grpc::ServerWriter<flowdriver::BenchmarkResultProto>* writer) override {
        for (int i = 0; i < 2; ++i) {
            flowdriver::BenchmarkResultProto result;
            result.set_total_requests(request->iterations() + i);
            result.set_successful_requests(i + 1);
            writer->Write(result);
        }
        return grpc::Status::OK;
    }

    grpc::Status UploadRequests(grpc::ServerContext*,
                                grpc::ServerReader<flowdriver::RequestConfigProto>* reader,
                                flowdriver::RequestResultProto* response) override {
        flowdriver::RequestConfigProto request;
        int count = 0;
        while (reader->Read(&request)) {
            ++count;
        }
        response->set_status_code(200);
        response->set_body("uploaded:" + std::to_string(count));
        return grpc::Status::OK;
    }

    grpc::Status Chat(grpc::ServerContext*,
                      grpc::ServerReaderWriter<flowdriver::RequestResultProto,
                                               flowdriver::RequestConfigProto>* stream) override {
        flowdriver::RequestConfigProto request;
        int count = 0;
        while (stream->Read(&request)) {
            flowdriver::RequestResultProto response;
            response.set_status_code(200);
            response.set_body("chat:" + std::to_string(++count) + ":" + request.method());
            stream->Write(response);
        }
        return grpc::Status::OK;
    }
};

class GrpcSmokeServer {
public:
    GrpcSmokeServer() {
        grpc::ServerBuilder builder;
        builder.AddListeningPort("127.0.0.1:0", grpc::InsecureServerCredentials(), &m_port);
        builder.RegisterService(&m_service);
        m_server = builder.BuildAndStart();
        if (!m_server) {
            throw std::runtime_error("Failed to start gRPC smoke server");
        }
    }

    ~GrpcSmokeServer() {
        if (m_server) {
            m_server->Shutdown();
            m_server->Wait();
        }
    }

    int port() const {
        return m_port;
    }

private:
    int m_port{0};
    SmokeFlowDriverService m_service;
    std::unique_ptr<grpc::Server> m_server;
};

unsigned short reserve_free_port() {
    net::io_context ioc;
    tcp::acceptor acceptor(ioc, tcp::endpoint(net::ip::make_address("127.0.0.1"), 0));
    return acceptor.local_endpoint().port();
}

void run_rest_smoke_test() {
    RestSmokeServer server;

    flowdriver::RestHandler handler;
    flowdriver::RequestConfig config;
    config.method = "GET";
    config.url = "http://127.0.0.1:" + std::to_string(server.port()) + "/smoke";
    config.timeout = std::chrono::milliseconds(3000);

    const auto result = handler.execute(config);
    expect(result.statusCode == 200, "REST smoke test: expected HTTP 200");
    expect(result.body.find("rest-ok") != std::string::npos,
           "REST smoke test: unexpected response body");
}

void run_websocket_smoke_test() {
    WebSocketSmokeServer server;

    flowdriver::WebSocketHandler handler;
    std::promise<std::string> message_promise;
    auto message_future = message_promise.get_future();

    QObject::connect(&handler, &flowdriver::WebSocketHandler::messageReceived,
                     [&message_promise](const std::string& message) {
                         try {
                             message_promise.set_value(message);
                         } catch (const std::future_error&) {
                             // Promise already satisfied.
                         }
                     });

    flowdriver::RequestConfig connect_config;
    connect_config.url = "ws://127.0.0.1:" + std::to_string(server.port()) + "/echo";
    connect_config.timeout = std::chrono::milliseconds(3000);
    handler.connect(connect_config);

    flowdriver::RequestConfig send_config;
    send_config.body = "ws-smoke";
    send_config.timeout = std::chrono::milliseconds(3000);
    const auto send_result = handler.execute(send_config);
    expect(send_result.statusCode == 200, "WebSocket smoke test: send failed");

    const bool received = wait_for_future_with_events(message_future, std::chrono::milliseconds(3000));
    expect(received, "WebSocket smoke test: no echoed message received");
    expect(message_future.get() == "ws-smoke",
           "WebSocket smoke test: echoed payload mismatch");

    handler.cancel();
}

void run_grpc_unary_smoke_test() {
    GrpcSmokeServer server;

    flowdriver::GrpcHandler handler;
    handler.loadProtoFile(FLOWDRIVER_PROTO_FILE);
    handler.setService("FlowDriver");
    handler.setMethod("ExecuteRequest");

    const std::string endpoint = "127.0.0.1:" + std::to_string(server.port());
    handler.setEndpoint(endpoint);
    handler.setUseSSL(false);

    flowdriver::RequestConfig config;
    config.url = endpoint;
    config.body = R"({"url":"https://example.com","method":"GET","timeoutMs":1000})";
    config.timeout = std::chrono::milliseconds(3000);

    const auto result = handler.execute(config);
    expect(result.statusCode == 200, "gRPC smoke test: expected OK status");
    expect(result.body.find("grpc-ok") != std::string::npos,
           "gRPC smoke test: unexpected response body");
}

void run_grpc_server_streaming_smoke_test() {
    GrpcSmokeServer server;

    flowdriver::GrpcHandler handler;
    handler.loadProtoFile(FLOWDRIVER_PROTO_FILE);
    handler.setService("FlowDriver");
    handler.setMethod("StreamBenchmark");
    handler.setEndpoint("127.0.0.1:" + std::to_string(server.port()));
    handler.setUseSSL(false);

    std::vector<QString> messages;
    QString stream_error;
    std::promise<void> finished_promise;
    auto finished = finished_promise.get_future();

    QObject::connect(&handler, &flowdriver::GrpcHandler::streamMessageReceived,
                     [&messages](const QString& message) {
                         messages.push_back(message);
                     });
    QObject::connect(&handler, &flowdriver::GrpcHandler::streamFinished,
                     [&finished_promise] {
                         try {
                             finished_promise.set_value();
                         } catch (const std::future_error&) {
                         }
                     });
    QObject::connect(&handler, &flowdriver::GrpcHandler::streamError,
                     [&stream_error](const QString& error) {
                         stream_error = error;
                     });

    flowdriver::RequestConfig config;
    config.url = "127.0.0.1:" + std::to_string(server.port());
    config.body = R"({"iterations":2})";
    config.timeout = std::chrono::milliseconds(3000);
    handler.startServerStreaming(config);

    expect(wait_for_future_with_events(finished, std::chrono::milliseconds(3000)),
           "gRPC server streaming smoke test: stream did not finish");
    expect(messages.size() == 2, "gRPC server streaming smoke test: expected two messages, got " +
                                     std::to_string(messages.size()) +
                                     (stream_error.isEmpty() ? "" : " error=" + stream_error.toStdString()));
}

void run_grpc_client_streaming_smoke_test() {
    GrpcSmokeServer server;

    flowdriver::GrpcHandler handler;
    handler.loadProtoFile(FLOWDRIVER_PROTO_FILE);
    handler.setService("FlowDriver");
    handler.setMethod("UploadRequests");
    handler.setEndpoint("127.0.0.1:" + std::to_string(server.port()));
    handler.setUseSSL(false);

    std::vector<QString> messages;
    QString stream_error;
    std::promise<void> finished_promise;
    auto finished = finished_promise.get_future();

    QObject::connect(&handler, &flowdriver::GrpcHandler::streamMessageReceived,
                     [&messages](const QString& message) {
                         messages.push_back(message);
                     });
    QObject::connect(&handler, &flowdriver::GrpcHandler::streamFinished,
                     [&finished_promise] {
                         try {
                             finished_promise.set_value();
                         } catch (const std::future_error&) {
                         }
                     });
    QObject::connect(&handler, &flowdriver::GrpcHandler::streamError,
                     [&stream_error](const QString& error) {
                         stream_error = error;
                     });

    flowdriver::RequestConfig config;
    config.url = "127.0.0.1:" + std::to_string(server.port());
    config.timeout = std::chrono::milliseconds(3000);
    handler.startClientStreaming(config);
    handler.sendStreamMessage(R"({"url":"https://example.com","method":"GET"})");
    handler.sendStreamMessage(R"({"url":"https://example.com","method":"POST"})");
    handler.finishClientStream();

    expect(wait_for_future_with_events(finished, std::chrono::milliseconds(3000)),
           "gRPC client streaming smoke test: stream did not finish");
    expect(!messages.empty() && messages.front().contains("uploaded:2"),
           "gRPC client streaming smoke test: unexpected response count=" +
               std::to_string(messages.size()) +
               (messages.empty() ? "" : " body=" + messages.front().toStdString()) +
               (stream_error.isEmpty() ? "" : " error=" + stream_error.toStdString()));
}

void run_grpc_bidirectional_streaming_smoke_test() {
    GrpcSmokeServer server;

    flowdriver::GrpcHandler handler;
    handler.loadProtoFile(FLOWDRIVER_PROTO_FILE);
    handler.setService("FlowDriver");
    handler.setMethod("Chat");
    handler.setEndpoint("127.0.0.1:" + std::to_string(server.port()));
    handler.setUseSSL(false);

    std::vector<QString> messages;
    std::promise<void> finished_promise;
    auto finished = finished_promise.get_future();

    QObject::connect(&handler, &flowdriver::GrpcHandler::streamMessageReceived,
                     [&messages](const QString& message) {
                         messages.push_back(message);
                     });
    QObject::connect(&handler, &flowdriver::GrpcHandler::streamFinished,
                     [&finished_promise] {
                         try {
                             finished_promise.set_value();
                         } catch (const std::future_error&) {
                         }
                     });

    flowdriver::RequestConfig config;
    config.url = "127.0.0.1:" + std::to_string(server.port());
    config.timeout = std::chrono::milliseconds(3000);
    handler.startBidirectionalStreaming(config);
    handler.sendStreamMessage(R"({"url":"https://example.com","method":"GET"})");
    handler.sendStreamMessage(R"({"url":"https://example.com","method":"POST"})");
    handler.finishClientStream();

    expect(wait_for_future_with_events(finished, std::chrono::milliseconds(3000)),
           "gRPC bidirectional streaming smoke test: stream did not finish");
    expect(messages.size() == 2, "gRPC bidirectional streaming smoke test: expected two responses");
}

void run_zeromq_smoke_test() {
    const auto port = reserve_free_port();
    const std::string endpoint = "tcp://127.0.0.1:" + std::to_string(port);

    flowdriver::ZeroMQHandler replier;
    flowdriver::ZeroMQHandler requester;
    replier.setTimeout(3000);
    requester.setTimeout(3000);

    replier.configure(flowdriver::ZeroMQHandler::Pattern::REQ_REP,
                      flowdriver::ZeroMQHandler::Role::REPLIER,
                      endpoint);
    requester.configure(flowdriver::ZeroMQHandler::Pattern::REQ_REP,
                        flowdriver::ZeroMQHandler::Role::REQUESTER,
                        endpoint);

    std::this_thread::sleep_for(std::chrono::milliseconds(150));

    flowdriver::RequestConfig config;
    config.body = "zmq-smoke";
    config.timeout = std::chrono::milliseconds(3000);

    const auto result = requester.execute(config);
    expect(result.statusCode == 200, "ZeroMQ smoke test: request failed");
    expect(result.body == "Reply to: zmq-smoke",
           "ZeroMQ smoke test: unexpected reply payload");

    requester.cancel();
    replier.cancel();
}

} // namespace

int main(int argc, char* argv[]) {
    [[maybe_unused]] QCoreApplication app(argc, argv);

    struct TestCase {
        const char* name;
        void (*run)();
    };

    const std::vector<TestCase> tests = {
        {"REST", &run_rest_smoke_test},
        {"WebSocket", &run_websocket_smoke_test},
        {"gRPC Unary", &run_grpc_unary_smoke_test},
        {"gRPC Server Streaming", &run_grpc_server_streaming_smoke_test},
        {"gRPC Client Streaming", &run_grpc_client_streaming_smoke_test},
        {"gRPC Bidirectional Streaming", &run_grpc_bidirectional_streaming_smoke_test},
        {"ZeroMQ", &run_zeromq_smoke_test},
    };

    int failed = 0;
    for (const auto& test : tests) {
        std::cout << "[SMOKE] " << test.name << " ... ";
        try {
            test.run();
            std::cout << "PASS" << std::endl;
        } catch (const std::exception& e) {
            ++failed;
            std::cout << "FAIL" << std::endl;
            std::cerr << "  reason: " << e.what() << std::endl;
        }
    }

    if (failed > 0) {
        std::cerr << "[SMOKE] Failed tests: " << failed << std::endl;
        return 1;
    }

    std::cout << "[SMOKE] All smoke tests passed" << std::endl;
    return 0;
}

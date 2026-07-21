// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "core/grpc_handler.hpp"
#include "core/rest_handler.hpp"
#include "core/websocket_handler.hpp"
#include "core/zeromq_handler.hpp"
#include "flowdriver.grpc.pb.h"
#include "flowdriver.pb.h"
#include "models/exchange_timeline_model.hpp"
#include "stores/session_store.hpp"
#include "stores/context_store.hpp"
#include "stores/proto_file_store.hpp"
#include "stores/certificate_store.hpp"
#include "controllers/graphql_controller.hpp"

#include <QCoreApplication>
#include <QEventLoop>
#include <QFile>
#include <QTemporaryDir>

#include <boost/asio.hpp>
#include <boost/beast/core.hpp>
#include <boost/beast/http.hpp>
#include <boost/beast/websocket.hpp>

#include <grpcpp/grpcpp.h>
#include <grpcpp/server.h>
#include <grpcpp/server_builder.h>
#include <grpcpp/ext/proto_server_reflection_plugin.h>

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

            const auto smokeHeaderView = req["x-smoke"];
            const std::string smokeHeader(smokeHeaderView.data(), smokeHeaderView.size());
            const auto targetView = req.target();
            const std::string target(targetView.data(), targetView.size());

            http::response<http::string_body> res{http::status::ok, req.version()};
            res.set(http::field::content_type, "application/json");
            res.body() = std::string(R"({"result":"rest-ok","method":")") +
                         std::string(req.method_string()) + R"(","target":")" +
                         target + R"(","header":")" + smokeHeader + R"("})";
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


class GraphqlSmokeServer {
public:
    GraphqlSmokeServer()
        : m_ioc()
        , m_acceptor(m_ioc, tcp::endpoint(net::ip::make_address("127.0.0.1"), 0))
        , m_worker([this] { run(); }) {}

    ~GraphqlSmokeServer() {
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

            const bool hasQuery = req.body().find("query Smoke") != std::string::npos;
            const bool hasVariable = req.body().find("flowdriver") != std::string::npos;

            http::response<http::string_body> res{hasQuery && hasVariable ? http::status::ok : http::status::bad_request,
                                                  req.version()};
            res.set(http::field::content_type, "application/json");
            res.body() = hasQuery && hasVariable
                             ? R"({"data":{"viewer":"flowdriver"}})"
                             : R"({"errors":[{"message":"invalid graphql smoke request"}]})";
            res.prepare_payload();
            http::write(socket, res);

            boost::system::error_code ec;
            socket.shutdown(tcp::socket::shutdown_both, ec);
        } catch (const std::exception&) {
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
        grpc::reflection::InitProtoReflectionServerBuilderPlugin();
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
    config.url = "http://127.0.0.1:" + std::to_string(server.port()) + "/smoke?source=flowdriver";
    config.headers.push_back({"x-smoke", "rest"});
    config.timeout = std::chrono::milliseconds(3000);

    const auto result = handler.execute(config);
    expect(result.statusCode == 200, "REST smoke test: expected HTTP 200");
    expect(result.body.find("rest-ok") != std::string::npos,
           "REST smoke test: unexpected response body");
    expect(result.body.find("source=flowdriver") != std::string::npos,
           "REST smoke test: query string was not sent");
    expect(result.body.find("\"header\":\"rest\"") != std::string::npos,
           "REST smoke test: custom header was not sent");
}


void run_graphql_smoke_test() {
    GraphqlSmokeServer server;

    flowdriver::ui::GraphqlController controller;
    std::promise<QVariantMap> response_promise;
    auto response_future = response_promise.get_future();
    QString error;

    QObject::connect(&controller, &flowdriver::ui::GraphqlController::responseReceived,
                     [&response_promise](const QVariantMap& response) {
                         try {
                             response_promise.set_value(response);
                         } catch (const std::future_error&) {
                         }
                     });
    QObject::connect(&controller, &flowdriver::ui::GraphqlController::errorOccurred,
                     [&error](const QString& message) {
                         error = message;
                     });

    const QString endpoint = QString("http://127.0.0.1:%1/graphql").arg(server.port());
    controller.executeQuery(endpoint,
                            "query Smoke($name: String!) { viewer(name: $name) }",
                            R"({"name":"flowdriver"})",
                            {});

    expect(wait_for_future_with_events(response_future, std::chrono::milliseconds(4000)),
           "GraphQL smoke test: response was not received" +
               (error.isEmpty() ? std::string{} : " error=" + error.toStdString()));

    const QVariantMap response = response_future.get();
    expect(response.value("statusCode").toInt() == 200, "GraphQL smoke test: expected HTTP 200");
    expect(response.value("body").toString().contains("flowdriver"),
           "GraphQL smoke test: unexpected response body");
}

void run_timeline_filter_smoke_test() {
    flowdriver::ui::ExchangeTimelineModel timeline;

    QVariantMap ws;
    ws["protocol"] = "WebSocket";
    ws["direction"] = "in";
    ws["title"] = "Received frame";
    ws["status"] = "received";
    timeline.addEvent(ws);

    QVariantMap zmq;
    zmq["protocol"] = "ZeroMQ";
    zmq["direction"] = "in";
    zmq["title"] = "Received frame";
    zmq["status"] = "received";
    timeline.addEvent(zmq);

    QVariantMap graphql;
    graphql["protocol"] = "GraphQL";
    graphql["direction"] = "in";
    graphql["title"] = "GraphQL response";
    graphql["status"] = "200";
    timeline.addEvent(graphql);

    QVariantMap httpError;
    httpError["protocol"] = "REST";
    httpError["direction"] = "exchange";
    httpError["title"] = "GET https://example.test/missing";
    httpError["status"] = "403";
    timeline.addEvent(httpError);

    QVariantMap error;
    error["protocol"] = "gRPC";
    error["direction"] = "error";
    error["title"] = "Call failed";
    error["status"] = "error";
    timeline.addEvent(error);

    timeline.setFilter("WebSocket");
    expect(timeline.count() == 1 && timeline.get(0).value("protocol").toString() == "WebSocket",
           "Timeline smoke test: WebSocket filter lost protocol identity");

    timeline.setFilter("ZeroMQ");
    expect(timeline.count() == 1 && timeline.get(0).value("protocol").toString() == "ZeroMQ",
           "Timeline smoke test: ZeroMQ filter lost protocol identity");

    timeline.setFilter("GraphQL");
    expect(timeline.count() == 1 && timeline.get(0).value("protocol").toString() == "GraphQL",
           "Timeline smoke test: GraphQL filter lost protocol identity");

    timeline.setFilter("Errors");
    expect(timeline.count() == 2,
           "Timeline smoke test: error filter should include transport errors and HTTP 4xx/5xx statuses");
    expect(timeline.get(0).value("status").toString() == "403" &&
               timeline.get(1).value("status").toString() == "error",
           "Timeline smoke test: error filter returned wrong events");
}

void run_resource_store_smoke_test() {
    QTemporaryDir tempDir;
    expect(tempDir.isValid(), "Resource store smoke test: failed to create temp dir");

    flowdriver::ui::SessionStore sessions;
    sessions.setStoragePathForTests(tempDir.path() + "/sessions");
    QVariantMap event;
    event["protocol"] = "REST";
    event["direction"] = "exchange";
    event["title"] = "GET /health";
    event["status"] = "200";
    QVariantList events;
    events.append(event);
    const QString sessionId = sessions.saveSession("Smoke Session", events);
    expect(!sessionId.isEmpty(), "Resource store smoke test: session id was empty");
    const QVariantMap loadedSession = sessions.loadSession(sessionId);
    expect(loadedSession.value("events").toList().size() == 1,
           "Resource store smoke test: session events were not preserved");

    flowdriver::ui::ContextStore contexts;
    contexts.setStoragePathForTests(tempDir.path() + "/contexts.json");
    const QString contextId = contexts.createContext("Smoke Context");
    contexts.addVariable(contextId, "baseUrl", "https://example.test");
    contexts.setActiveContextId(contextId);
    const auto resolved = contexts.resolveValue("{{baseUrl}}/v1");
    expect(resolved.ok && resolved.value == "https://example.test/v1",
           "Resource store smoke test: context variable was not resolved");
    const auto missing = contexts.resolveValue("{{missing}}/v1");
    expect(!missing.ok && missing.missing.contains("missing"),
           "Resource store smoke test: missing context variable was not reported");

    QFile protoFile(tempDir.path() + "/smoke.proto");
    expect(protoFile.open(QIODevice::WriteOnly | QIODevice::Text),
           "Resource store smoke test: failed to create proto file");
    protoFile.write("syntax = \"proto3\";\n");
    protoFile.close();

    flowdriver::ui::ProtoFileStore protoFiles;
    protoFiles.setStoragePathForTests(tempDir.path() + "/proto-files.json");
    protoFiles.addProtoFile(protoFile.fileName());
    expect(protoFiles.count() == 1 && protoFiles.get(0).value("exists").toBool(),
           "Resource store smoke test: proto file was not tracked");
    protoFile.remove();
    protoFiles.reload();
    expect(!protoFiles.get(0).value("exists").toBool(),
           "Resource store smoke test: missing proto file was not marked");

    flowdriver::ui::CertificateStore certificates;
    certificates.setStoragePathForTests(tempDir.path() + "/certificates.json");
    const QString certId = certificates.saveProfile("", "Broken Cert", tempDir.path() + "/missing-ca.pem",
                                                    "", "", false, {"REST", "gRPC", "WebSocket"});
    expect(!certId.isEmpty(), "Resource store smoke test: certificate profile was not saved");
    expect(!certificates.getProfile(certId).value("valid").toBool(),
           "Resource store smoke test: missing certificate file should be invalid");
    expect(certificates.readPemFile(tempDir.path() + "/missing-ca.pem").isEmpty(),
           "Resource store smoke test: missing PEM read should be empty");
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


void run_grpc_reflection_smoke_test() {
    GrpcSmokeServer server;

    flowdriver::GrpcHandler handler;
    handler.setEndpoint("127.0.0.1:" + std::to_string(server.port()));
    handler.setUseSSL(false);
    handler.loadServerReflection();

    const QStringList services = handler.getAvailableServices();
    expect(services.contains("flowdriver.FlowDriver"),
           "gRPC reflection smoke test: reflected services did not include flowdriver.FlowDriver");

    const QStringList methods = handler.getServiceMethods("flowdriver.FlowDriver");
    expect(methods.contains("ExecuteRequest") && methods.contains("Chat"),
           "gRPC reflection smoke test: reflected methods were incomplete");

    handler.setService("flowdriver.FlowDriver");
    handler.setMethod("ExecuteRequest");

    flowdriver::RequestConfig config;
    config.url = "127.0.0.1:" + std::to_string(server.port());
    config.body = R"({"url":"https://example.com","method":"GET","timeoutMs":1000})";
    config.timeout = std::chrono::milliseconds(3000);

    const auto result = handler.execute(config);
    expect(result.statusCode == 200, "gRPC reflection smoke test: expected OK status");
    expect(result.body.find("grpc-ok") != std::string::npos,
           "gRPC reflection smoke test: unexpected response body");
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

void run_zeromq_push_pull_smoke_test() {
    const auto port = reserve_free_port();
    const std::string endpoint = "tcp://127.0.0.1:" + std::to_string(port);

    flowdriver::ZeroMQHandler puller;
    flowdriver::ZeroMQHandler pusher;
    puller.setTimeout(3000);
    pusher.setTimeout(3000);

    std::promise<std::string> received_promise;
    auto received = received_promise.get_future();
    QObject::connect(&puller, &flowdriver::ZeroMQHandler::messageReceived,
                     [&received_promise](const QString& message) {
                         try {
                             received_promise.set_value(message.toStdString());
                         } catch (const std::future_error&) {
                         }
                     });

    puller.configure(flowdriver::ZeroMQHandler::Pattern::PUSH_PULL,
                     flowdriver::ZeroMQHandler::Role::PULLER,
                     endpoint);
    pusher.configure(flowdriver::ZeroMQHandler::Pattern::PUSH_PULL,
                     flowdriver::ZeroMQHandler::Role::PUSHER,
                     endpoint);

    std::this_thread::sleep_for(std::chrono::milliseconds(200));

    flowdriver::RequestConfig config;
    config.body = "push-pull-smoke";
    config.timeout = std::chrono::milliseconds(3000);
    const auto result = pusher.execute(config);

    expect(result.statusCode == 200, "ZeroMQ PUSH/PULL smoke test: send failed");
    expect(wait_for_future_with_events(received, std::chrono::milliseconds(3000)),
           "ZeroMQ PUSH/PULL smoke test: puller did not receive message");
    expect(received.get() == "push-pull-smoke",
           "ZeroMQ PUSH/PULL smoke test: payload mismatch");

    pusher.cancel();
    puller.cancel();
}

void run_zeromq_pub_sub_smoke_test() {
    const auto port = reserve_free_port();
    const std::string endpoint = "tcp://127.0.0.1:" + std::to_string(port);

    flowdriver::ZeroMQHandler publisher;
    flowdriver::ZeroMQHandler subscriber;
    publisher.setTimeout(3000);
    subscriber.setTimeout(3000);

    std::promise<std::string> received_promise;
    auto received = received_promise.get_future();
    QObject::connect(&subscriber, &flowdriver::ZeroMQHandler::messageReceived,
                     [&received_promise](const QString& message) {
                         try {
                             received_promise.set_value(message.toStdString());
                         } catch (const std::future_error&) {
                         }
                     });

    publisher.configure(flowdriver::ZeroMQHandler::Pattern::PUB_SUB,
                        flowdriver::ZeroMQHandler::Role::PUBLISHER,
                        endpoint);
    subscriber.configure(flowdriver::ZeroMQHandler::Pattern::PUB_SUB,
                         flowdriver::ZeroMQHandler::Role::SUBSCRIBER,
                         endpoint);

    std::this_thread::sleep_for(std::chrono::milliseconds(500));

    flowdriver::RequestConfig config;
    config.body = "pub-sub-smoke";
    config.timeout = std::chrono::milliseconds(3000);
    const auto result = publisher.execute(config);

    expect(result.statusCode == 200, "ZeroMQ PUB/SUB smoke test: publish failed");
    expect(wait_for_future_with_events(received, std::chrono::milliseconds(3000)),
           "ZeroMQ PUB/SUB smoke test: subscriber did not receive message");
    expect(received.get() == "pub-sub-smoke",
           "ZeroMQ PUB/SUB smoke test: payload mismatch");

    subscriber.cancel();
    publisher.cancel();
}



void run_external_grpc_reflection_smoke_test() {
    flowdriver::GrpcHandler handler;
    handler.setEndpoint("grpc.postman-echo.com:443");
    handler.setUseSSL(false);
    handler.loadServerReflection();

    const QStringList services = handler.getAvailableServices();
    expect(!services.isEmpty(), "External gRPC reflection smoke test: no services returned");
}

void run_external_rest_smoke_test() {
    flowdriver::RestHandler handler;
    flowdriver::RequestConfig config;
    config.method = "GET";
    config.url = "https://postman-echo.com/get?hello=flowdriver";
    config.headers.push_back({"x-flowdriver-smoke", "external-rest"});
    config.timeout = std::chrono::milliseconds(10000);

    const auto result = handler.execute(config);
    expect(result.statusCode == 200, "External REST smoke test: expected HTTP 200");
    expect(result.body.find("flowdriver") != std::string::npos,
           "External REST smoke test: response did not echo query data");
}

void run_external_graphql_smoke_test() {
    flowdriver::ui::GraphqlController controller;
    std::promise<QVariantMap> response_promise;
    auto response_future = response_promise.get_future();
    QString error;

    QObject::connect(&controller, &flowdriver::ui::GraphqlController::responseReceived,
                     [&response_promise](const QVariantMap& response) {
                         try {
                             response_promise.set_value(response);
                         } catch (const std::future_error&) {
                         }
                     });
    QObject::connect(&controller, &flowdriver::ui::GraphqlController::errorOccurred,
                     [&error](const QString& message) {
                         error = message;
                     });

    controller.executeQuery("https://graphql.postman-echo.com/graphql",
                            "{ __typename }",
                            "{}",
                            {});

    expect(wait_for_future_with_events(response_future, std::chrono::milliseconds(10000)),
           "External GraphQL smoke test: response was not received" +
               (error.isEmpty() ? std::string{} : " error=" + error.toStdString()));

    const QVariantMap response = response_future.get();
    const QString body = response.value("body").toString();
    expect(response.value("statusCode").toInt() == 200, "External GraphQL smoke test: expected HTTP 200");
    expect(body.contains("__typename") && body.contains("Query"),
           "External GraphQL smoke test: response did not include expected echo schema data");
}

void run_external_websocket_smoke_test() {
    flowdriver::WebSocketHandler handler;
    std::promise<std::string> message_promise;
    auto message_future = message_promise.get_future();

    QObject::connect(&handler, &flowdriver::WebSocketHandler::messageReceived,
                     [&message_promise](const std::string& message) {
                         try {
                             message_promise.set_value(message);
                         } catch (const std::future_error&) {
                         }
                     });

    flowdriver::RequestConfig connect_config;
    connect_config.url = "wss://ws.postman-echo.com/raw";
    connect_config.timeout = std::chrono::milliseconds(10000);
    handler.connect(connect_config);

    flowdriver::RequestConfig send_config;
    send_config.body = R"({"type":"ping","source":"flowdriver"})";
    send_config.timeout = std::chrono::milliseconds(10000);
    const auto send_result = handler.execute(send_config);
    expect(send_result.statusCode == 200, "External WebSocket smoke test: send failed");

    expect(wait_for_future_with_events(message_future, std::chrono::milliseconds(10000)),
           "External WebSocket smoke test: no echoed message received");
    expect(message_future.get().find("flowdriver") != std::string::npos,
           "External WebSocket smoke test: echoed payload mismatch");

    handler.cancel();
}

} // namespace

int main(int argc, char* argv[]) {
    [[maybe_unused]] QCoreApplication app(argc, argv);

    struct TestCase {
        const char* group;
        const char* name;
        void (*run)();
        bool external{false};
    };

    const std::vector<TestCase> tests = {
        {"rest", "REST", &run_rest_smoke_test},
        {"graphql", "GraphQL", &run_graphql_smoke_test},
        {"timeline", "Timeline Filters", &run_timeline_filter_smoke_test},
        {"resources", "Resource Stores", &run_resource_store_smoke_test},
        {"websocket", "WebSocket", &run_websocket_smoke_test},
        {"grpc", "gRPC Reflection", &run_grpc_reflection_smoke_test},
        {"grpc", "gRPC Unary", &run_grpc_unary_smoke_test},
        {"grpc", "gRPC Server Streaming", &run_grpc_server_streaming_smoke_test},
        {"grpc", "gRPC Client Streaming", &run_grpc_client_streaming_smoke_test},
        {"grpc", "gRPC Bidirectional Streaming", &run_grpc_bidirectional_streaming_smoke_test},
        {"zeromq", "ZeroMQ REQ/REP", &run_zeromq_smoke_test},
        {"zeromq", "ZeroMQ PUSH/PULL", &run_zeromq_push_pull_smoke_test},
        {"zeromq", "ZeroMQ PUB/SUB", &run_zeromq_pub_sub_smoke_test, false},
        {"external-rest", "External REST Postman Echo", &run_external_rest_smoke_test, true},
        {"external-graphql", "External GraphQL Postman Echo", &run_external_graphql_smoke_test, true},
        {"external-websocket", "External WebSocket Postman Echo", &run_external_websocket_smoke_test, true},
        {"external-grpc", "External gRPC Postman Reflection", &run_external_grpc_reflection_smoke_test, true},
    };

    std::string only;
    bool include_external = false;
    for (int i = 1; i < argc; ++i) {
        const std::string arg = argv[i];
        if (arg == "--list") {
            for (const auto& test : tests) {
                std::cout << test.group << "	" << test.name;
                if (test.external) {
                    std::cout << "	" << "external";
                }
                std::cout << std::endl;
            }
            return 0;
        }
        if (arg == "--external") {
            include_external = true;
            continue;
        }
        if (arg == "--only" && i + 1 < argc) {
            only = argv[++i];
        }
    }

    int failed = 0;
    int executed = 0;
    for (const auto& test : tests) {
        const bool selected = only.empty() || only == test.group || only == test.name || (only == "external" && test.external);
        if (!selected) {
            continue;
        }
        if (test.external && only.empty() && !include_external) {
            continue;
        }

        ++executed;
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

    if (executed == 0) {
        std::cerr << "[SMOKE] No tests matched filter: " << only << std::endl;
        return 2;
    }

    if (failed > 0) {
        std::cerr << "[SMOKE] Failed tests: " << failed << std::endl;
        return 1;
    }

    std::cout << "[SMOKE] All selected smoke tests passed" << std::endl;
    return 0;
}

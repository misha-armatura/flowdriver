// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "core/websocket_handler.hpp"
#include "core/error.hpp"
#include <boost/beast/core.hpp>
#include <boost/beast/websocket.hpp>
#include <boost/beast/ssl.hpp>
#include <boost/asio/strand.hpp>
#include <boost/beast/websocket/ssl.hpp>
#include <boost/url.hpp>
#include <boost/asio/buffer.hpp>
#include <optional>
#include <QCoreApplication>

namespace beast = boost::beast;
namespace websocket = beast::websocket;
namespace net = boost::asio;
namespace ssl = net::ssl;
namespace urls = boost::urls;

namespace flowdriver {

WebSocketHandler::WebSocketHandler(QObject* parent) 
    : ProtocolHandler(parent)
    , m_ioc()
    , m_sslCtx(ssl::context::tlsv12_client)
    , m_resolver(m_ioc)
    , m_workGuard(net::make_work_guard(m_ioc))
    , m_ioThread([this] { m_ioc.run(); }) 
{
    m_sslCtx.set_verify_mode(ssl::verify_peer);
    m_sslCtx.set_default_verify_paths();
    
    // Set up message handler to emit signal
    setMessageHandler([this](std::string_view msg) {
        emit messageReceived(std::string(msg));
    });
    
    // Set up error handler to emit signal  
    setErrorHandler([this](const Error& err) {
        emit errorOccurred(QString::fromStdString(err.what()));
    });
}

WebSocketHandler::~WebSocketHandler() {
    cancel();
    m_workGuard.reset();
    if (m_ioThread.joinable()) {
        m_ioThread.join();
    }
}

void WebSocketHandler::connect(const RequestConfig& config) {
        try {
            auto result = urls::parse_uri(config.url);
            if (!result) {
                throw Error(ErrorCode::INVALID_CONFIG, "Invalid WebSocket URL format");
            }

            auto parsed_url = *result;
            if (parsed_url.scheme() != "ws" && parsed_url.scheme() != "wss") {
                throw Error(ErrorCode::INVALID_CONFIG, "URL must start with ws:// or wss://");
            }

            bool is_secure = parsed_url.scheme() == "wss";
            std::string host = std::string(parsed_url.host());
            if (host.empty()) {
                throw Error(ErrorCode::INVALID_CONFIG, "Invalid host in WebSocket URL");
            }

            std::string port = parsed_url.has_port() ?
                std::string(parsed_url.port()) :
                (is_secure ? "443" : "80");

            // Build target with path and query
            std::string target = std::string(parsed_url.path());
            if (target.empty()) {
                target = "/";
            }
            if (parsed_url.has_query()) {
                target += "?" + std::string(parsed_url.query());
            }

            auto const results = m_resolver.resolve(host, port);
            if (results.empty()) {
                throw Error(ErrorCode::NETWORK_ERROR, "Failed to resolve host");
            }

            if (is_secure) {
                auto ws = std::make_unique<websocket::stream<beast::ssl_stream<beast::tcp_stream>>>(m_ioc, m_sslCtx);
                
                // Set SNI hostname
                SSL_set_tlsext_host_name(ws->next_layer().native_handle(), host.c_str());
                
                // Connect
                auto& lowest = beast::get_lowest_layer(*ws);
                if (config.timeout.count() > 0) lowest.expires_after(config.timeout);
                lowest.connect(results);
                
                // SSL handshake
                if (config.timeout.count() > 0) lowest.expires_after(config.timeout);
                ws->next_layer().handshake(ssl::stream_base::client);
                
                // WebSocket handshake
                ws->set_option(websocket::stream_base::decorator(
                    [&config](websocket::request_type& req) {
                        auto version = std::string(QCoreApplication::applicationVersion().toUtf8().constData());
                        req.set(beast::http::field::user_agent, "FlowDriver/" + version + " WebSocket Client");
                        
                        // Add all headers from config
                        for (const auto& header : config.headers) {
                            req.set(header.name, header.value);
                        }
                    }));
                
                if (config.timeout.count() > 0) lowest.expires_after(config.timeout);
                ws->handshake(host, target);
                m_ws = std::move(ws);
            } else {
                auto ws = std::make_unique<websocket::stream<beast::tcp_stream>>(m_ioc);
                
                // Connect
                auto& lowest = beast::get_lowest_layer(*ws);
                if (config.timeout.count() > 0) lowest.expires_after(config.timeout);
                lowest.connect(results);
                
                // WebSocket handshake
                ws->set_option(websocket::stream_base::decorator(
                    [&config](websocket::request_type& req) {
                        auto version = std::string(QCoreApplication::applicationVersion().toUtf8().constData());
                        req.set(beast::http::field::user_agent, "FlowDriver/" + version + " WebSocket Client");
                        
                        // Add headers from config (if any)
                        for (const auto& header : config.headers) {
                            req.set(header.name, header.value);
                        }
                    }));
                
                beast::error_code ec;
                if (config.timeout.count() > 0) lowest.expires_after(config.timeout);
                ws->handshake(host, target, ec);
                if (ec) {
                    std::string error_msg = std::string("WebSocket handshake failed: ") + ec.message();
                    throw Error(ErrorCode::NETWORK_ERROR, error_msg);
                }
                
                m_ws = std::move(ws);
            }

            // Start reading
            doRead();
            
            emit connected();

        } catch (const boost::system::system_error& e) {
            throw Error(ErrorCode::NETWORK_ERROR, std::string("Connection failed: ") + e.what());
        } catch (const Error& e) {
            throw;
        } catch (const std::exception& e) {
            throw Error(ErrorCode::UNKNOWN, std::string("Unexpected error: ") + e.what());
        }
    }

RequestResult WebSocketHandler::execute(const RequestConfig& config) {
        if (m_ws.valueless_by_exception() || !std::visit([](const auto& ws) { return ws != nullptr; }, m_ws)) {
            throw Error(ErrorCode::NETWORK_ERROR, "WebSocket not connected");
        }

        try {
            const std::string payload = config.body;
            std::visit([&config](auto& ws) {
                if constexpr (std::is_same_v<std::remove_reference_t<decltype(*ws)>, websocket::stream<beast::tcp_stream>>) {
                    if (config.timeout.count() > 0) ws->next_layer().expires_after(config.timeout);
                } else {
                    if (config.timeout.count() > 0) beast::get_lowest_layer(ws->next_layer()).expires_after(config.timeout);
                }
            }, m_ws);
            std::visit([&payload](auto& ws) {
                ws->write(boost::asio::buffer(payload));
            }, m_ws);

            RequestResult result;
            result.statusCode = 200;
            result.body = payload;
            result.metrics.bytesSent = payload.size();
            return result;
        } catch (const boost::system::system_error& e) {
            if (e.code() == net::error::timed_out) {
                throw Error(ErrorCode::TIMEOUT, e.what());
            }
            throw Error(ErrorCode::NETWORK_ERROR, e.what());
        }
    }

std::future<RequestResult> WebSocketHandler::executeAsync(const RequestConfig& config) {
        return std::async(std::launch::async, [this, config]() {
            return execute(config);
        });
    }

void WebSocketHandler::cancel() {
        if (!m_ws.valueless_by_exception()) {
            boost::system::error_code ec;
            bool hadConnection = false;
            std::visit([&ec, &hadConnection](auto& ws) {
                if (ws) {
                    hadConnection = true;
                    ws->close(websocket::close_code::normal, ec);
                    ws.reset();
                }
            }, m_ws);
            if (hadConnection) {
                emit disconnected();
            }
        }
    }

void WebSocketHandler::setMessageHandler(MessageCallback callback) {
        m_messageCallback = std::move(callback);
    }

void WebSocketHandler::setErrorHandler(ErrorCallback callback) {
        m_errorCallback = std::move(callback);
    }


void WebSocketHandler::doRead() {
        std::visit([this](auto& ws) {
            if (ws) {
                ws->async_read(
                    m_readBuffer,
                    [this](beast::error_code ec, std::size_t bytes_transferred) {
                        if (!ec) {
                            if (m_messageCallback) {
                                std::string_view message(
                                    static_cast<char*>(m_readBuffer.data().data()),
                                    bytes_transferred);
                                m_messageCallback(message);
                            }
                            
                            m_readBuffer.consume(bytes_transferred);
                            doRead();
                        } else if (ec == websocket::error::closed) {
                            const bool hadConnection = std::visit([](const auto& ws) {
                                return ws != nullptr;
                            }, m_ws);
                            std::visit([](auto& ws) {
                                ws.reset();
                            }, m_ws);
                            if (hadConnection) {
                                emit disconnected();
                            }
                        } else if (m_errorCallback) {
                            m_errorCallback(Error(ErrorCode::NETWORK_ERROR, ec.message()));
                            const bool hadConnection = std::visit([](const auto& ws) {
                                return ws != nullptr;
                            }, m_ws);
                            std::visit([](auto& ws) {
                                ws.reset();
                            }, m_ws);
                            if (hadConnection) {
                                emit disconnected();
                            }
                        }
                    });
            }
        }, m_ws);
    }



} // namespace flowdriver 

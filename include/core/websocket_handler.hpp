// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include "protocol_handler.hpp"
#include <QWebSocket>
#include <QUrl>
#include <QNetworkRequest>
#include "core/error.hpp"
#include <boost/beast/core.hpp>
#include <boost/beast/websocket.hpp>
#include <boost/beast/ssl.hpp>
#include <boost/asio/ssl.hpp>
#include <boost/asio/ip/tcp.hpp>
#include <boost/url.hpp>
#include <boost/url/url_view_base.hpp>
#include <boost/url/url.hpp>
#include <boost/url/parse.hpp>
#include <atomic>
#include <functional>
#include <string>
#include <thread>
#include <variant>

namespace flowdriver {

class WebSocketHandler : public ProtocolHandler {
    Q_OBJECT
    Q_DISABLE_COPY(WebSocketHandler)

public:
    using MessageCallback = std::function<void(std::string_view)>;
    using ErrorCallback = std::function<void(const Error&)>;

    explicit WebSocketHandler(QObject* parent = nullptr);
    ~WebSocketHandler() override;

    /**
     * @brief Connect to WebSocket server
     * @param config Request configuration containing URL and headers
     */
    void connect(const RequestConfig& config);

    /**
     * @brief Send message asynchronously
     * @param config Request configuration
     */
    std::future<RequestResult> executeAsync(const RequestConfig& config) override;
    
    /**
     * @brief Send message synchronously
     * @param config Request configuration
     */
    RequestResult execute(const RequestConfig& config) override;

    /**
     * @brief Close the WebSocket connection
     */
    void cancel() override;
    void validateConfig(const RequestConfig&) override {}
    void configureSsl(const std::string& root_ca_path, bool insecure_skip_verify);

    /**
     * @brief Set message handler callback
     * @param callback Function to handle incoming messages
     */
    void setMessageHandler(MessageCallback callback);

    /**
     * @brief Set error handler callback
     * @param callback Function to handle errors
     */
    void setErrorHandler(ErrorCallback callback);

signals:
    void connected();
    void disconnected();
    void messageReceived(const std::string& message);
    void errorOccurred(const QString& message);

private:
    void doRead();
    
    boost::asio::io_context m_ioc;
    boost::asio::ssl::context m_sslCtx;
    boost::asio::ip::tcp::resolver m_resolver;
    boost::asio::executor_work_guard<boost::asio::io_context::executor_type> m_workGuard;
    std::thread m_ioThread;
    
    std::variant<
        std::unique_ptr<boost::beast::websocket::stream<boost::beast::tcp_stream>>,
        std::unique_ptr<boost::beast::websocket::stream<boost::beast::ssl_stream<boost::beast::tcp_stream>>>
    > m_ws;
    
    boost::beast::flat_buffer m_readBuffer;
    MessageCallback m_messageCallback;
    ErrorCallback m_errorCallback;
    std::atomic<bool> m_connected{false};
};

} // namespace flowdriver 

// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include "core/protocol_handler.hpp"
#include <boost/beast/core.hpp>
#include <boost/beast/http.hpp>
#include <boost/beast/ssl.hpp>
#include <boost/asio/ssl.hpp>
#include <concepts>
#include <span>
#include <memory>
#include <functional>

namespace flowdriver {

// Helper function to parse URLs
std::tuple<std::string, std::string, std::string> parseUrl(const std::string& url);

class RestHandler final : public ProtocolHandler {
public:
    // Add SSL verification callback type
    using VerifyCallback = std::function<bool(bool, boost::asio::ssl::verify_context&)>;
    
    RestHandler();
    ~RestHandler() override;

    // Add method to set custom verification
    void setSSLVerifyCallback(VerifyCallback callback);

    std::future<RequestResult> executeAsync(const RequestConfig& config) override;
    RequestResult execute(const RequestConfig& config) override;
    void cancel() override;
    void validateConfig(const RequestConfig& config) override { ProtocolHandler::validateConfig(config); }

    // SSL configuration using Beast's SSL context
    void setSSLContext(std::shared_ptr<boost::asio::ssl::context> ctx);
    void configureSsl(const std::string& root_ca_path, bool insecure_skip_verify);
    
    // Add connection pooling
    void setMaxConnections(size_t max_connections);

private:
    boost::asio::io_context m_ioc;
    std::shared_ptr<boost::asio::ssl::context> m_sslCtx;
    boost::asio::executor_work_guard<boost::asio::io_context::executor_type> m_workGuard;
};

} // namespace flowdriver 

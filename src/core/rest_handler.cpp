#include "core/rest_handler.hpp"
#include "core/error.hpp"
#include <boost/beast/http.hpp>
#include <boost/beast/core.hpp>
#include <boost/beast/ssl.hpp>
#include <boost/beast/version.hpp>
#include <boost/asio/strand.hpp>
#include <boost/asio/ssl/error.hpp>
#include <boost/asio/error.hpp>
#include <boost/asio/ssl/stream.hpp>
#include <boost/asio/strand.hpp>
#include <variant>
#include <chrono>
#include <iostream>
#include <QCoreApplication>

namespace beast = boost::beast;
namespace http = beast::http;
namespace net = boost::asio;
namespace ssl = boost::asio::ssl;

namespace flowdriver {

using ssl_stream_t = beast::ssl_stream<beast::tcp_stream>;
using stream_variant_t = std::variant<beast::tcp_stream*, ssl_stream_t*>;

// Add this helper function before the RestHandler class implementation
std::tuple<std::string, std::string, std::string> parseUrl(const std::string& url) {
    std::string host;
    std::string port = "80";
    std::string target = "/";

    // Remove protocol if present
    size_t start = 0;
    if (url.substr(0, 7) == "http://") {
        start = 7;
    } else if (url.substr(0, 8) == "https://") {
        start = 8;
        port = "443"; // Default HTTPS port
    }

    // Find the first slash after the host[:port]
    size_t pathStart = url.find('/', start);
    
    // Extract host[:port]
    std::string hostPort = url.substr(start, pathStart == std::string::npos ? std::string::npos : pathStart - start);
    
    // Split host and port if port is specified
    size_t colonPos = hostPort.find(':');
    if (colonPos != std::string::npos) {
        host = hostPort.substr(0, colonPos);
        port = hostPort.substr(colonPos + 1);
    } else {
        host = hostPort;
    }

    // Extract target path
    if (pathStart != std::string::npos) {
        target = url.substr(pathStart);
    }

    return {host, port, target};
}

namespace {
    void log_ssl_errors() {
        unsigned long err = ERR_get_error();
        while (err) {
            char buf[256];
            std::cout << "SSL Error: " << buf << std::endl;
            err = ERR_get_error();
        }
    }

    void dump_cert_info(SSL* ssl) {
        X509* cert = SSL_get_peer_certificate(ssl);
        if (cert) {
            std::cout << "Server certificate:" << std::endl;
            char* subject = X509_NAME_oneline(X509_get_subject_name(cert), nullptr, 0);
            char* issuer = X509_NAME_oneline(X509_get_issuer_name(cert), nullptr, 0);
            std::cout << "  Subject: " << subject << std::endl;
            std::cout << "  Issuer: " << issuer << std::endl;
            OPENSSL_free(subject);
            OPENSSL_free(issuer);
            X509_free(cert);
        } else {
            std::cout << "No certificate provided by peer" << std::endl;
        }
    }
}

// Constructor implementation moved to public section below

std::future<RequestResult> RestHandler::executeAsync(const RequestConfig& config) {
        return std::async(std::launch::async, [this, config]() {
            try {
                // Basic validation and timeout setup
                if (config.timeout.count() > 0) {
                    // Note: boost::beast sync ops dont take a deadline directly; we will set TCP timeouts
                    // using expires_after on the underlying stream before each blocking op.
                }
                std::cout << "Executing request: " << config.url << std::endl;

                auto [host, port, target] = parseUrl(config.url);
                bool use_ssl = config.url.substr(0, 8) == "https://";

                std::cout << "Parsed URL - Host: " << host << " Port: " << port << " Target: " << target << " SSL: " << use_ssl << std::endl;

                // Create request
                http::request<http::string_body> req{
                    http::string_to_verb(config.method),
                    target,
                    11  // HTTP/1.1
                };

                req.set(http::field::host, host);
                auto version = std::string(QCoreApplication::applicationVersion().toUtf8().constData());
                req.set(http::field::user_agent, "FlowDriver/" + version);

                // Add headers
                for (const auto& header : config.headers) {
                    req.set(header.name, header.value);
                }

                // Add body if present
                if (!config.body.empty()) {
                    req.body() = config.body;
                    req.prepare_payload();
                }

                // Create stream
                beast::tcp_stream base_stream(m_ioc);
                std::unique_ptr<beast::ssl_stream<beast::tcp_stream>> ssl_stream;

                // Resolve endpoint
                std::cout << "Resolving hostname..." << std::endl;
                auto resolver = net::ip::tcp::resolver(m_ioc);
                auto const endpoints = resolver.resolve(host, port);
                std::cout << "Resolved " << endpoints.size() << " endpoints" << std::endl;

                // Buffer for response
                beast::flat_buffer buffer;
                http::response<http::string_body> res;

                if (use_ssl) {
                    std::cout << "Setting up SSL stream..." << std::endl;
                    ssl_stream = std::make_unique<beast::ssl_stream<beast::tcp_stream>>(
                        std::move(base_stream), *m_sslCtx);

                    std::cout << "Setting SNI hostname: " << host << std::endl;
                    if (!SSL_set_tlsext_host_name(ssl_stream->native_handle(), host.c_str())) {
                        throw beast::system_error(
                            beast::error_code(
                                static_cast<int>(::ERR_get_error()),
                                net::error::get_ssl_category()),
                                "Failed to set SNI Hostname");
                    }

                    std::cout << "Connecting to endpoint..." << std::endl;
                    auto& lowest = beast::get_lowest_layer(*ssl_stream);
                    if (config.timeout.count() > 0) lowest.expires_after(config.timeout);
                    lowest.connect(endpoints);

                    std::cout << "Starting SSL handshake..." << std::endl;
                    ssl_stream->handshake(ssl::stream_base::client);
                    std::cout << "SSL handshake completed successfully" << std::endl;

                    // Dump certificate info
                    dump_cert_info(ssl_stream->native_handle());

                    std::cout << "Writing request..." << std::endl;
                    if (config.timeout.count() > 0) beast::get_lowest_layer(*ssl_stream).expires_after(config.timeout);
                    http::write(*ssl_stream, req);

                    std::cout << "Reading response..." << std::endl;
                    if (config.timeout.count() > 0) beast::get_lowest_layer(*ssl_stream).expires_after(config.timeout);
                    http::read(*ssl_stream, buffer, res);

                    std::cout << "Starting SSL shutdown..." << std::endl;
                    beast::error_code ec;
                    ssl_stream->shutdown(ec);

                    if(ec &&
                         ec != beast::errc::not_connected &&
                         ec != net::error::eof &&
                         ec.category() != net::ssl::error::get_stream_category()) {
                        std::cout << "SSL shutdown unexpected error: " << ec.message() << std::endl;
                    } else {
                        std::cout << "SSL connection closed cleanly" << std::endl;
                    }
                } else {
                    std::cout << "Connecting non-SSL stream..." << std::endl;
                    if (config.timeout.count() > 0) base_stream.expires_after(config.timeout);
                    base_stream.connect(endpoints);

                    std::cout << "Writing request..." << std::endl;
                    if (config.timeout.count() > 0) base_stream.expires_after(config.timeout);
                    http::write(base_stream, req);

                    std::cout << "Reading response..." << std::endl;
                    if (config.timeout.count() > 0) base_stream.expires_after(config.timeout);
                    http::read(base_stream, buffer, res);
                }

                // Prepare result
                RequestResult result;
                result.statusCode = res.result_int();
                result.body = res.body();

                for (const auto& header : res) {
                    result.headers.push_back({
                        std::string(header.name_string()),
                        std::string(header.value())
                    });
                }

                return result;

            } catch (const beast::system_error& e) {
                std::cout << "Beast error: " << e.what() << std::endl;
                if (e.code() == net::error::timed_out) {
                    throw Error(ErrorCode::TIMEOUT, e.what());
                }
                throw Error(ErrorCode::NETWORK_ERROR, e.what());
            } catch (const std::exception& e) {
                std::cout << "General error: " << e.what() << std::endl;
                throw Error(ErrorCode::UNKNOWN, e.what());
            }
        });
    }

// Implementation of public interface
RestHandler::RestHandler() 
    : m_ioc()
    , m_workGuard(net::make_work_guard(m_ioc)) {
    
    std::cout << "Initializing SSL context..." << std::endl;
    
    // Create SSL context with system certificates
    m_sslCtx = std::make_shared<ssl::context>(ssl::context::tlsv12_client);
    m_sslCtx->set_default_verify_paths();
    m_sslCtx->set_verify_mode(ssl::verify_peer);
    
    std::cout << "SSL context initialized" << std::endl;
}

RestHandler::~RestHandler() = default;

RequestResult RestHandler::execute(const RequestConfig& config) {
    return executeAsync(config).get();
}

void RestHandler::setSSLContext(std::shared_ptr<ssl::context> ctx) {
    m_sslCtx = ctx;
}

void RestHandler::cancel() {
    // Implement if needed
}

} // namespace flowdriver 

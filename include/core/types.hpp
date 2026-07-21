// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include <string>
#include <vector>
#include <chrono>
#include <optional>
#include <variant>

namespace flowdriver {

/**
 * @brief Common types used across the application
 */
struct Header {
    std::string name;
    std::string value;
};

enum class Protocol {
    REST,
    WEBSOCKET,
    GRPC,
    ZEROMQ
};

enum class AuthType {
    NONE,
    BASIC,
    BEARER,
    API_KEY
};

struct AuthConfig {
    AuthType type{AuthType::NONE};
    std::string username;
    std::string password;
    std::string token;
    std::string apiKey;
    std::string apiKeyLocation;
    std::string apiKeyName;
};

struct RequestConfig {
    Protocol protocol{Protocol::REST};
    std::string method;
    std::string url;
    std::vector<Header> headers;
    std::string body;
    std::optional<AuthConfig> auth;
    std::chrono::milliseconds timeout{5000};
};

struct RequestMetrics {
    std::chrono::microseconds totalTime{0};
    std::chrono::microseconds dnsTime{0};
    std::chrono::microseconds connectTime{0};
    std::chrono::microseconds tlsTime{0};
    std::chrono::microseconds firstByteTime{0};
    size_t bytesSent{0};
    size_t bytesReceived{0};
};

struct RequestResult {
    int statusCode{0};
    std::vector<Header> headers;
    std::string body;
    RequestMetrics metrics;
    std::string error;
};

} // namespace flowdriver 
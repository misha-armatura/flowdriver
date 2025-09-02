#include "../../include/core/auth_manager.hpp"
#include "../../include/core/error.hpp"
#include <boost/beast/core/detail/base64.hpp>
#include <format>

namespace flowdriver {

AuthManager::AuthManager() = default;
AuthManager::~AuthManager() = default;

void AuthManager::setBasicAuth(std::string_view username, std::string_view password) {
    m_authType = AuthType::BASIC;
    m_credentials = std::format("{}:{}", username, password);
}

void AuthManager::setBearerToken(std::string_view token, TokenRefreshCallback refresh_callback) {
    m_authType = AuthType::BEARER;
    m_token = std::string(token);
    m_refreshCallback = std::move(refresh_callback);
}

void AuthManager::setApiKey(std::string_view name, std::string_view value, bool in_header) {
    m_authType = AuthType::API_KEY;
    m_apiKeyName = std::string(name);
    m_apiKeyValue = std::string(value);
    m_apiKeyInHeader = in_header;
}

void AuthManager::applyAuth(std::vector<Header>& headers) {
    switch (m_authType) {
        case AuthType::BASIC: {
            std::size_t encoded_size = boost::beast::detail::base64::encoded_size(m_credentials.size());
            std::string encoded;
            encoded.resize(encoded_size);
            
            encoded.resize(boost::beast::detail::base64::encode(
                encoded.data(),
                m_credentials.data(),
                m_credentials.size()
            ));
            
            headers.push_back({"Authorization", std::format("Basic {}", encoded)});
            break;
        }
        case AuthType::BEARER: {
            if (m_refreshCallback && shouldRefreshToken()) {
                m_token = m_refreshCallback();
            }
            headers.push_back({"Authorization", std::format("Bearer {}", m_token)});
            break;
        }
        case AuthType::API_KEY:
            if (m_apiKeyInHeader) {
                headers.push_back({m_apiKeyName, m_apiKeyValue});
            }
            break;
        default:
            break;
    }
}

bool AuthManager::shouldRefreshToken() const {
    // Implement token expiration check
    return false;
}

} // namespace flowdriver

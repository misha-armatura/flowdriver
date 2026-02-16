// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "models/request_manager.hpp"
#include "core/rest_handler.hpp"
#include "core/websocket_handler.hpp"
#include "core/zeromq_handler.hpp"
#include <QVariantMap>
#include <QTimer>
#include <future>
#include <chrono>
#include <QFile>
#include <QTextStream>
#include <QUrl>
#include <QUrlQuery>
#include <nlohmann/json.hpp>

namespace flowdriver::ui {

namespace {
constexpr const char* kGrpcStreamingDisabledMessage =
    "gRPC streaming methods are disabled in beta. Select a unary method.";

QString mergeQueryStringIntoUrl(const QString& url, const QString& queryString) {
    if (queryString.isEmpty()) {
        return url;
    }

    QUrl parsedUrl(url);
    if (!parsedUrl.isValid()) {
        const QChar separator = url.contains('?') ? '&' : '?';
        return url + separator + queryString;
    }

    QUrlQuery mergedQuery(parsedUrl);
    const QUrlQuery extraQuery(queryString);
    const auto extraItems = extraQuery.queryItems(QUrl::FullyDecoded);
    for (const auto& [name, value] : extraItems) {
        if (!name.isEmpty()) {
            mergedQuery.addQueryItem(name, value);
        }
    }
    parsedUrl.setQuery(mergedQuery);
    return parsedUrl.toString(QUrl::FullyEncoded);
}

QString mergeQueryParamsIntoUrl(const QString& url, const QVariantList& queryParams) {
    if (queryParams.isEmpty()) {
        return url;
    }

    QUrl parsedUrl(url);
    if (!parsedUrl.isValid()) {
        return url;
    }

    QUrlQuery mergedQuery(parsedUrl);
    for (const auto& item : queryParams) {
        const QVariantMap map = item.toMap();
        const QString name = map.value("name").toString();
        if (!name.isEmpty()) {
            mergedQuery.addQueryItem(name, map.value("value").toString());
        }
    }
    parsedUrl.setQuery(mergedQuery);
    return parsedUrl.toString(QUrl::FullyEncoded);
}

} // namespace

RequestManager::RequestManager(QObject* parent)
    : QObject(parent)
    , m_handler(nullptr)
    , m_isLoading(false)
    , m_currentProtocol("REST")  // We start with REST by default
    , m_isConnected(false)
    , m_protoFilePath("")
{
    initializeProtocolHandler(); 
}

void RequestManager::setCurrentProtocol(const QString& protocol) {
    if (m_currentProtocol != protocol) {
        
        if (m_zmqHandler) {
            m_zmqHandler->cancel();
            m_zmqHandler.reset();
        }
        if (m_wsHandler) {
            m_wsHandler->cancel();
            m_wsHandler.reset();
        }
        if (m_restHandler) {
            m_restHandler.reset();
        }
        if (m_grpcHandler) {
            m_grpcHandler.reset();
        }
        
        m_currentProtocol = protocol;
        m_isConnected = false;
        
        // FIXME need to implement this more correctly
        if (protocol == "gRPC") {
            m_grpcHandler = std::make_unique<GrpcHandler>();
            m_handler = m_grpcHandler.get();
            // If we already have a proto file path, load it
            if (!m_protoFilePath.isEmpty()) {
                try {
                    loadGrpcProtoFile(m_protoFilePath);
                } catch (const std::exception& e) {
                    emit errorOccurred(QString("Failed to load proto file: %1").arg(e.what()));
                }
            }
        } else {
            initializeProtocolHandler();  // Handle other protocols
        }
        
        emit protocolChanged();
        emit connectionStatusChanged();
    }
}

void RequestManager::setCurrentRole(const QString &role)
{
    if (m_currentRole != role) {
        m_currentRole = role;
        emit currentRoleChanged();
    }
}

void RequestManager::setAuthModel(AuthModel* model) {
    if (m_authModel != model) {
        m_authModel = model;
        emit authModelChanged();
    }
}

bool RequestManager::validateRestRequest(const QString& method, const QString& url) {
    // Validate URL
    if (url.isEmpty()) {
        emit errorOccurred("URL cannot be empty");
        return false;
    }
    
    // Basic URL validation
    if (!url.startsWith("http://") && !url.startsWith("https://")) {
        emit errorOccurred("URL must start with http:// or https://");
        return false;
    }
    
    // Validate method
    const QStringList validMethods = {"GET", "POST", "PUT", "DELETE", "PATCH", "HEAD", "OPTIONS"};
    if (!validMethods.contains(method)) {
        emit errorOccurred("Invalid HTTP method: " + method);
        return false;
    }
    
    return true;
}

void RequestManager::executeRequest(const QString& method, const QString& url, const QVariantList& headers, const QString& body) {
    executeRequestWithQuery(method, url, headers, body, "");
}

void RequestManager::executeRequestWithQuery(const QString& method, const QString& url, const QVariantList& headers,
                                             const QString& body, const QString& queryString) {
    if (m_isLoading) {
        emit errorOccurred("A request is already in progress");
        return;
    }
    
    if (!validateRestRequest(method, url)) {
        return;
    }
    
    try {
        m_isLoading = true;
        emit loadingChanged();
        
        if (m_currentProtocol != "REST") {
            setCurrentProtocol("REST");
        }

        QString finalUrl = mergeQueryStringIntoUrl(url, queryString);
        if (m_authModel) {
            finalUrl = mergeQueryParamsIntoUrl(finalUrl, m_authModel->getAuthQueryParams());
        }
        
        RequestConfig config = prepareConfig(method, finalUrl, headers, body);
        // Allow setting timeout via UI later; default from types.hpp already set
        
        if (m_authModel) {
            auto authHeaders = m_authModel->getAuthHeaders();
            for (const auto& header : authHeaders) {
                config.headers.push_back({
                    std::string(header.toMap()["name"].toString().toUtf8().constData()),
                    std::string(header.toMap()["value"].toString().toUtf8().constData())
                });
            }
        }
        
        // Validate early
        m_restHandler->validateConfig(config);
        m_currentRequest = m_restHandler->executeAsync(config);
        
        // Timer to check for completion of request
        QTimer::singleShot(COMPLETION_TIMEOUT, this, &RequestManager::checkRequest);
        
        
    } catch (const Error& e) {
        m_isLoading = false;
        emit loadingChanged();
        emit errorOccurred(QString::fromStdString(e.what()));
    } catch (const std::exception& e) {
        m_isLoading = false;
        emit loadingChanged();
        emit errorOccurred(QString("Error: %1").arg(e.what()));
    }
}

void RequestManager::cancelRequest() {
    if (m_handler && m_isLoading) {
        m_handler->cancel();
        m_isLoading = false;
        emit loadingChanged();
    }
}

void RequestManager::initializeProtocolHandler() {
    
    if (m_zmqHandler) {
        m_zmqHandler->cancel();
        m_zmqHandler.reset();
    }
    if (m_wsHandler) {
        m_wsHandler->cancel();
        m_wsHandler.reset();
    }
    if (m_restHandler) {
        m_restHandler.reset();
    }
    
    m_handler = nullptr;
    m_isConnected = false;

    try {
        if (m_currentProtocol == "REST") {
            m_restHandler = std::make_unique<RestHandler>();
            m_handler = m_restHandler.get();
        } else if (m_currentProtocol == "WebSocket") {
            m_wsHandler = std::make_unique<WebSocketHandler>(this);
            QObject::connect(m_wsHandler.get(), &WebSocketHandler::connected,
                    this, &RequestManager::onWebSocketConnected);
            QObject::connect(m_wsHandler.get(), &WebSocketHandler::disconnected,
                    this, &RequestManager::onWebSocketDisconnected);
            QObject::connect(m_wsHandler.get(), &WebSocketHandler::messageReceived,
                    [this](const std::string& msg) {
                        QVariantMap response;
                        response["body"] = QString::fromStdString(msg);
                        response["statusCode"] = 200;
                        emit responseReceived(response);
                    });
            m_handler = m_wsHandler.get();
        } else if (m_currentProtocol == "ZeroMQ") {
            if (!m_zmqHandler) {
                m_zmqHandler = std::make_unique<ZeroMQHandler>(this);
                
                connect(m_zmqHandler.get(), &ZeroMQHandler::messageReceived,
                        this, [this](const QString& message) {
                           
                            if (m_currentRole == "REPLIER" ||
                                m_currentRole == "SUBSCRIBER" ||
                                m_currentRole == "PULLER" ||
                                m_currentRole == "ROUTER") {
                                QVariantMap response;
                                response["body"] = message;
                                response["statusCode"] = 200;
                                emit responseReceived(response);
                            }
                        });
                
                connect(m_zmqHandler.get(), &ZeroMQHandler::errorOccurred,
                        this, &RequestManager::errorOccurred);
            }
            m_handler = m_zmqHandler.get();
        }
        emit protocolChanged();
    } catch (const std::exception& e) {
        emit errorOccurred(QString("Failed to initialize protocol: %1").arg(e.what()));
    }
}

RequestConfig RequestManager::prepareConfig(const QString& method, const QString& url,
                                          const QVariantList& headers, const QString& body) {
    RequestConfig config;
    config.method = std::string(method.toUtf8().constData());
    config.url = std::string(url.toUtf8().constData());

    for (const auto& header : headers) {
        auto map = header.toMap();
        config.headers.push_back({
            std::string(map["name"].toString().toUtf8().constData()),
            std::string(map["value"].toString().toUtf8().constData())
        });
    }

    if (!body.isEmpty()) {
        config.body = std::string(body.toUtf8().constData());
    }

    return config;
}

void RequestManager::handleZMQMessage(const std::string& message) {
    QVariantMap response;
    response["body"] = QString::fromStdString(message);
    response["statusCode"] = 200;
    response["content_type"] = "application/json";

    emit responseReceived(response);
}

void RequestManager::executeZMQRequest(const QString& method, const QString& endpoint,
                                     const QString& role, const QString& body) {
    
    if (!m_zmqHandler) {
        emit errorOccurred("ZMQ handler not initialized");
        return;
    }

    try {
        RequestConfig config;
        config.url = std::string(endpoint.toUtf8().constData());
        config.body = std::string(body.toUtf8().constData());
        config.method = std::string(method.toUtf8().constData());
        
        
        emit messageSent(body);
        
        auto result = m_zmqHandler->execute(config);
        
        ///TODO fixit
        if (!result.body.empty() && role == "REQUESTER") {
            QVariantMap response;
            response["body"] = QString::fromStdString(result.body);
            response["statusCode"] = 200;
            emit responseReceived(response);
        }
        
    } catch (const Error& e) {
        m_isConnected = false;
        emit connectionStatusChanged();
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

void RequestManager::handleZMQError(const QString& error) {
    emit errorOccurred(QString("ZMQ Error: %1").arg(error));
}

void RequestManager::connectWebSocket(const QString& url) {
    if (!m_wsHandler) {
        emit errorOccurred("WebSocket handler not initialized");
        return;
    }

    // Auto-prepend ws:// if no protocol specified
    QString finalUrl = url;
    if (!url.startsWith("ws://") && !url.startsWith("wss://")) {
        finalUrl = "ws://" + url;
    }

    try {
        RequestConfig config;
        config.url = std::string(finalUrl.toUtf8().constData());
        
        if (m_authModel) {
            auto authHeaders = m_authModel->getAuthHeaders();
            for (const auto& header : authHeaders) {
                auto map = header.toMap();
                config.headers.push_back({
                    std::string(map["name"].toString().toUtf8().constData()),
                    std::string(map["value"].toString().toUtf8().constData())
                });
            }
        }
        
        m_wsHandler->connect(config);
        
    } catch (const Error& e) {
        m_isConnected = false;
        emit connectionStatusChanged();
        emit errorOccurred(QString::fromStdString(e.what()));
    } catch (const std::exception& e) {
        m_isConnected = false;
        emit connectionStatusChanged();
        emit errorOccurred(QString("Failed to establish WebSocket connection: %1").arg(e.what()));
    }
}

void RequestManager::disconnect() {
    if (m_wsHandler) {
        m_wsHandler->cancel();
    }
    if (m_zmqHandler) {
        m_zmqHandler->cancel();
    }
    
    m_isConnected = false;
    emit connectionStatusChanged();
    emit disconnected();
}

void RequestManager::sendWebSocketMessage(const QString& message) {
    if (!m_isConnected) {
        emit errorOccurred("Not connected");
        return;
    }

    try {
        if (auto ws = dynamic_cast<WebSocketHandler*>(m_handler)) {
            RequestConfig config;
            config.body = std::string(message.toUtf8().constData());
            config.timeout = std::chrono::milliseconds(3000);
            ws->execute(config);
            emit messageSent(message);
        }
    } catch (const Error& e) {
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

void RequestManager::executeGrpcRequest(const QString& requestBody) {

    if (!m_grpcHandler) {
        QString error = "gRPC handler not initialized";
        emit errorOccurred(error);
        return;
    }
    
    if (m_grpcEndpoint.isEmpty()) {
        QString error = "gRPC endpoint not set";
        emit errorOccurred(error);
        return;
    }

    if (m_isLoading) {
        QString error = "Request already in progress";
        emit errorOccurred(error);
        return;
    }

    if (!isCurrentGrpcMethodUnary()) {
        emit errorOccurred(kGrpcStreamingDisabledMessage);
        return;
    }
    
    try {
        m_isLoading = true;
        emit loadingChanged();
        
        RequestConfig config;
        config.body = requestBody.isEmpty() ? "{}" : std::string(requestBody.toUtf8().constData());
        config.url = std::string(m_grpcEndpoint.toUtf8().constData());
        // Attach auth headers as metadata for gRPC
        if (m_authModel) {
            auto authHeaders = m_authModel->getAuthHeaders();
            if (!authHeaders.isEmpty()) {
                m_grpcHandler->setAuthMetadata(authHeaders);
            }
        }
        // Apply SSL credential material if provided
        if (m_grpcUseSSL) {
            m_grpcHandler->setSslCredentials(std::string(m_rootCertPem.toUtf8().constData()),
                                             std::string(m_clientCertPem.toUtf8().constData()),
                                             std::string(m_clientKeyPem.toUtf8().constData()));
        }
        
        
        RequestResult result = m_grpcHandler->execute(config);
        
        if (result.statusCode != 200) {
            QString errorMsg = QString::fromStdString(result.error);
            if (errorMsg.isEmpty()) {
                errorMsg = QString("gRPC request failed with status code: %1").arg(result.statusCode);
            }
            emit errorOccurred(errorMsg);
        }
        
        QVariantMap response = convertResultToVariantMap(result);
        m_lastResponse = response;
        emit responseReceived(response);
        
    } catch (const Error& e) {
        QString error = QString::fromStdString(e.what());
        emit errorOccurred(error);
    } catch (const std::exception& e) {
        QString error = QString("Unexpected error: %1").arg(e.what());
        emit errorOccurred(error);
    }
    
    m_isLoading = false;
    emit loadingChanged();
}

void RequestManager::checkRequest() {
    if (!m_currentRequest.valid()) {
        m_isLoading = false;
        emit loadingChanged();
        return;
    }

    auto status = m_currentRequest.wait_for(std::chrono::milliseconds(0));
    if (status == std::future_status::ready) {
        try {
            RequestResult result = m_currentRequest.get();



            // Convert to QVariantMap and emit signal
            QVariantMap response = convertResultToVariantMap(result);
            m_lastResponse = response;  // Store the last response
            emit responseReceived(response);


        } catch (const std::exception& e) {
            emit errorOccurred(QString("Error: %1").arg(e.what()));
        }

        m_isLoading = false;
        emit loadingChanged();
    } else {

        QTimer::singleShot(CHECK_REQUEST_TIMEOUT, this, &RequestManager::checkRequest);
    }
}

void RequestManager::connectZMQ(const QString& endpoint, const QString& pattern, const QString& role) {
    try {
        auto zmqPattern = convertPattern(pattern);
        auto zmqRole = convertZMQRole(role);
        
        if (!m_zmqHandler) {
            throw Error(ErrorCode::INVALID_STATE, "ZMQ handler not initialized");
        }

        m_zmqHandler->configure(zmqPattern, zmqRole, std::string(endpoint.toUtf8().constData()));
        m_currentRole = role;
        
        m_isConnected = true;
        emit connectionStatusChanged();
        emit connected();
        
    } catch (const Error& e) {
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

void RequestManager::loadGrpcProtoFile(const QString& path) {
    try {
        if (!m_grpcHandler) {
            m_grpcHandler = std::make_unique<GrpcHandler>();
            m_handler = m_grpcHandler.get();
        }
        
        m_grpcHandler->loadProtoFile(std::string(path.toUtf8().constData()));
        
        // Update available services
        m_grpcServices = m_grpcHandler->getAvailableServices();
        
        // Clear existing service methods
        m_grpcServiceMethods.clear();
        
        // Cache methods for each service
        for (const auto& service : m_grpcServices) {
            QStringList methods = m_grpcHandler->getServiceMethods(std::string(service.toUtf8().constData()));
            m_grpcServiceMethods[service] = methods;
        }
        
        // Set initial service if available
        if (!m_grpcServices.isEmpty()) {
            setGrpcService(m_grpcServices.first());
        }

        emit grpcServicesChanged();
        emit grpcMethodsChanged();
    } catch (const Error& e) {
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

QStringList RequestManager::getGrpcMethods(const QString& service) {
    QStringList methods = m_grpcServiceMethods.value(service, QStringList());
    return methods;
}

void RequestManager::setGrpcService(const QString& service) {
    if (m_currentGrpcService != service) {
        m_currentGrpcService = service;
        if (m_grpcHandler) {
            try {
                m_grpcHandler->setService(std::string(service.toUtf8().constData()));
                QStringList methods = m_grpcHandler->getServiceMethods(std::string(service.toUtf8().constData()));
                m_grpcServiceMethods[service] = methods;
                emit grpcMethodsChanged();
            } catch (const Error& e) {
                emit errorOccurred(QString::fromStdString(e.what()));
            }
        }
    }
}

void RequestManager::setGrpcMethod(const QString& method) {
    if (m_currentGrpcMethod != method) {
        m_currentGrpcMethod = method;
        if (m_grpcHandler) {
            m_grpcHandler->setMethod(std::string(method.toUtf8().constData()));
            emit currentMethodStreamTypeChanged();
        }
    }
}

void RequestManager::setGrpcEndpoint(const QString& endpoint) {
    if (m_grpcEndpoint != endpoint) {
        m_grpcEndpoint = endpoint;
        if (m_grpcHandler) {
            try {
                m_grpcHandler->setEndpoint(std::string(endpoint.toUtf8().constData()));
                emit grpcEndpointChanged();
            } catch (const Error& e) {
                emit errorOccurred(QString::fromStdString(e.what()));
            }
        }
    }
}

void RequestManager::setGrpcUseSSL(bool use) {
    if (m_grpcUseSSL != use) {
        m_grpcUseSSL = use;
        if (m_grpcHandler) {
            m_grpcHandler->setUseSSL(use);
        }
        emit grpcUseSSLChanged();
    }
}

void RequestManager::setGrpcSslPem(const QString& rootCertPem,
                                   const QString& clientCertPem,
                                   const QString& clientKeyPem) {
    m_rootCertPem = rootCertPem;
    m_clientCertPem = clientCertPem;
    m_clientKeyPem = clientKeyPem;
    if (m_grpcHandler && m_grpcUseSSL) {
        m_grpcHandler->setSslCredentials(std::string(m_rootCertPem.toUtf8().constData()),
                                         std::string(m_clientCertPem.toUtf8().constData()),
                                         std::string(m_clientKeyPem.toUtf8().constData()));
    }
}

void RequestManager::setProtoFilePath(const QString& path) {
    if (m_protoFilePath != path) {
        m_protoFilePath = path;
        if (m_grpcHandler) {
            try {
                loadGrpcProtoFile(path);
            } catch (const std::exception& e) {
                emit errorOccurred(QString("Failed to load proto file: %1").arg(e.what()));
            }
        }
        emit protoFilePathChanged();
    }
}

void RequestManager::exportResponse(const QString& format) {
    if (!m_lastResponse.contains("body") || m_lastResponse["body"].toString().isEmpty()) {
        emit errorOccurred("No response to export");
        return;
    }
    
    emit exportRequested(format, m_lastResponse);
}

Q_INVOKABLE void RequestManager::saveResponseToFile(const QString& filePath, const QString& format, const QVariantMap& response) {
    QFile file(filePath);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) {
        emit errorOccurred("Failed to open file for writing");
        return;
    }
    
    QTextStream out(&file);
    
    if (format == "JSON") {
        out << response["body"].toString();
    } else if (format == "CSV") {
        QString body = response["body"].toString();
        try {
            auto json = nlohmann::json::parse(std::string(body.toUtf8().constData()));
            if (json.is_array()) {
                if (!json.empty() && json[0].is_object()) {
                    // Write header
                    bool first = true;
                    for (auto& [key, value] : json[0].items()) {
                        if (!first) out << ",";
                        out << QString::fromStdString(key);
                        first = false;
                    }
                    out << "\n";
                    
                    // Write data
                    for (auto& item : json) {
                        first = true;
                        for (auto& [key, value] : item.items()) {
                            if (!first) out << ",";
                            out << QString::fromStdString(value.dump());
                            first = false;
                        }
                        out << "\n";
                    }
                }
            }
        } catch (const std::exception& e) {
            emit errorOccurred("Failed to parse JSON for CSV export");
        }
    } else if (format == "HTML") {
        out << "<!DOCTYPE html>\n<html>\n<head>\n";
        out << "<title>FlowDriver Response</title>\n";
        out << "<style>body{font-family:sans-serif;margin:20px}pre{background:#f5f5f5;padding:10px;border-radius:5px}</style>\n";
        out << "</head>\n<body>\n";
        out << "<h1>Response</h1>\n";
        out << "<h2>Status: " << response["statusCode"].toInt() << "</h2>\n";
        out << "<h3>Headers:</h3>\n<ul>\n";
        
        for (const QVariant& header : response["headers"].toList()) {
            QVariantMap headerMap = header.toMap();
            out << "<li><strong>" << headerMap["name"].toString() << ":</strong> " 
                << headerMap["value"].toString() << "</li>\n";
        }
        
        out << "</ul>\n<h3>Body:</h3>\n";
        out << "<pre>" << response["body"].toString() << "</pre>\n";
        out << "</body>\n</html>";
    }
    
    file.close();
    emit exportCompleted();
}

void RequestManager::clearMessages() {
    emit messagesCleared();
}

// Streaming implementation
void RequestManager::startGrpcServerStreaming(const QString& requestBody) {
    Q_UNUSED(requestBody);
    emit errorOccurred(kGrpcStreamingDisabledMessage);
}

void RequestManager::startGrpcClientStreaming() {
    emit errorOccurred(kGrpcStreamingDisabledMessage);
}

void RequestManager::startGrpcBidirectionalStreaming() {
    emit errorOccurred(kGrpcStreamingDisabledMessage);
}

void RequestManager::sendGrpcStreamMessage(const QString& message) {
    Q_UNUSED(message);
    emit errorOccurred(kGrpcStreamingDisabledMessage);
}

void RequestManager::finishGrpcClientStream() {
    emit errorOccurred(kGrpcStreamingDisabledMessage);
}

void RequestManager::cancelGrpcStream() {
    emit errorOccurred(kGrpcStreamingDisabledMessage);
}

QString RequestManager::getMethodStreamType(const QString& service, const QString& method) const {
    if (!m_grpcHandler) {
        return "🔄 Unary";
    }
    
    try {
        return m_grpcHandler->getMethodStreamTypeString(std::string(service.toUtf8().constData()), std::string(method.toUtf8().constData()));
    } catch (const std::exception&) {
        return "🔄 Unary";
    }
}

QString RequestManager::getCurrentMethodStreamType() const {
    if (m_currentGrpcService.isEmpty() || m_currentGrpcMethod.isEmpty()) {
        return "🔄 Unary";
    }
    
    return getMethodStreamType(m_currentGrpcService, m_currentGrpcMethod);
}

bool RequestManager::isCurrentGrpcMethodUnary() const {
    if (!m_grpcHandler) {
        return true;
    }
    if (m_currentGrpcService.isEmpty() || m_currentGrpcMethod.isEmpty()) {
        return true;
    }
    try {
        auto streamType = m_grpcHandler->getMethodStreamType(
            std::string(m_currentGrpcService.toUtf8().constData()),
            std::string(m_currentGrpcMethod.toUtf8().constData()));
        return streamType == GrpcStreamType::UNARY;
    } catch (const std::exception&) {
        return true;
    }
}

void RequestManager::connectGrpcStreamingSignals() {
    if (!m_grpcHandler) {
        return;
    }
    
    // Connect streaming signals (use Qt::UniqueConnection to avoid duplicates)
    connect(m_grpcHandler.get(), &GrpcHandler::streamMessageReceived,
            this, &RequestManager::grpcStreamMessageReceived, Qt::UniqueConnection);
    
    connect(m_grpcHandler.get(), &GrpcHandler::streamFinished,
            this, [this]() {
                m_isLoading = false;
        emit loadingChanged();
                m_grpcStreamingActive = false;
                emit grpcStreamingActiveChanged();
                emit grpcStreamFinished();
            }, Qt::UniqueConnection);
    
    connect(m_grpcHandler.get(), &GrpcHandler::streamError,
            this, [this](const QString& error) {
                m_isLoading = false;
        emit loadingChanged();
                m_grpcStreamingActive = false;
                emit grpcStreamingActiveChanged();
                emit grpcStreamError(error);
            }, Qt::UniqueConnection);
}

} // namespace flowdriver::ui 

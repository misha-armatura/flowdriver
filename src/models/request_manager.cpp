#include "models/request_manager.hpp"
#include "core/rest_handler.hpp"
#include "core/websocket_handler.hpp"
#include "core/zeromq_handler.hpp"
#include <QVariantMap>
#include <QTimer>
#include <iostream>
#include <future>
#include <chrono>
#include <QFile>
#include <QTextStream>
#include <nlohmann/json.hpp>

namespace flowdriver::ui {

RequestManager::RequestManager(QObject* parent)
    : QObject(parent)
    , m_handler(nullptr)
    , m_isLoading(false)
    , m_currentProtocol("REST")  // We start with REST by default
    , m_isConnected(false)
    , m_protoFilePath("")
{
    std::cout << "RequestManager initializing..." << std::endl;
    initializeProtocolHandler(); 
    std::cout << "RequestManager initialized with " << m_currentProtocol.toStdString() << " protocol" << std::endl;
}

void RequestManager::setCurrentProtocol(const QString& protocol) {
    if (m_currentProtocol != protocol) {
        std::cout << "Switching protocol from " << m_currentProtocol.toStdString() << " to " << protocol.toStdString() << std::endl;
        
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
        
        RequestConfig config = prepareConfig(method, url, headers, body);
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
        
        std::cout << "Executing REST request: " << method.toStdString() << " " << url.toStdString() << std::endl;
        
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
    std::cout << "Initializing protocol handler for: " << m_currentProtocol.toStdString() << std::endl;
    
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
            std::cout << "REST handler initialized" << std::endl;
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
            std::cout << "WebSocket handler initialized" << std::endl;
        } else if (m_currentProtocol == "ZeroMQ") {
            if (!m_zmqHandler) {
                m_zmqHandler = std::make_unique<ZeroMQHandler>(this);
                
                connect(m_zmqHandler.get(), &ZeroMQHandler::messageReceived,
                        this, [this](const QString& message) {
                            std::cout << "ZMQ message received: " << message.toStdString() << std::endl;
                           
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
            std::cout << "ZeroMQ handler initialized" << std::endl;
        }
        emit protocolChanged();
    } catch (const std::exception& e) {
        std::cout << "Error initializing protocol handler: " << e.what() << std::endl;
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
    std::cout << "Executing ZMQ request: " << method.toStdString() << " " << endpoint.toStdString() << " " << role.toStdString() << " " << body.toStdString() << std::endl;
    
    if (!m_zmqHandler) {
        std::cout << "ZMQ handler not initialized!" << std::endl;
        emit errorOccurred("ZMQ handler not initialized");
        return;
    }

    try {
        RequestConfig config;
        config.url = std::string(endpoint.toUtf8().constData());
        config.body = std::string(body.toUtf8().constData());
        config.method = std::string(method.toUtf8().constData());
        
        std::cout << "Executing ZMQ request with config" << std::endl;
        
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
        std::cout << "Error executing ZMQ request: " << e.what() << std::endl;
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
        std::cout << "No protocol specified, using: " << finalUrl.toStdString() << std::endl;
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
        
    } catch (const std::exception& e) {
        std::cout << "Failed to connect WebSocket: " << e.what() << std::endl;
        emit errorOccurred("Failed to establish WebSocket connection");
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
            ws->executeAsync(config);
            emit messageSent(message);
        }
    } catch (const Error& e) {
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

void RequestManager::executeGrpcRequest(const QString& requestBody) {
    std::cout << "Starting gRPC request execution" << std::endl;
    std::cout << "Request body: " << requestBody.toStdString() << std::endl;
    std::cout << "Current service: " << m_currentGrpcService.toStdString() << std::endl;
    std::cout << "Current method: " << m_currentGrpcMethod.toStdString() << std::endl;
    std::cout << "Endpoint: " << m_grpcEndpoint.toStdString() << std::endl;

    if (!m_grpcHandler) {
        QString error = "gRPC handler not initialized";
        std::cout << "Error: " << error.toStdString() << std::endl;
        emit errorOccurred(error);
        return;
    }
    
    if (m_grpcEndpoint.isEmpty()) {
        QString error = "gRPC endpoint not set";
        std::cout << "Error: " << error.toStdString() << std::endl;
        emit errorOccurred(error);
        return;
    }

    if (m_isLoading) {
        QString error = "Request already in progress";
        std::cout << "Error: " << error.toStdString() << std::endl;
        emit errorOccurred(error);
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
        
        std::cout << "Executing gRPC request with config:" << std::endl;
        std::cout << "- URL: " << config.url << std::endl;
        std::cout << "- Body: " << config.body << std::endl;
        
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
        std::cout << "Error executing gRPC request: " << error.toStdString() << std::endl;
        emit errorOccurred(error);
    } catch (const std::exception& e) {
        QString error = QString("Unexpected error: %1").arg(e.what());
        std::cout << error.toStdString() << std::endl;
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

            std::cout << "Request result:" << std::endl;
            std::cout << "- Status code: " << result.statusCode << std::endl;
            std::cout << "- Body: " << result.body << std::endl;
            std::cout << "- Error: " << result.error << std::endl;


            // Convert to QVariantMap and emit signal
            QVariantMap response = convertResultToVariantMap(result);
            m_lastResponse = response;  // Store the last response
            emit responseReceived(response);

            std::cout << "Request completed with status code: " << result.statusCode << std::endl;
            std::cout << "Response body: " << result.body << std::endl;

        } catch (const std::exception& e) {
            std::cout << "Error getting request result: " << e.what() << std::endl;
            emit errorOccurred(QString("Error: %1").arg(e.what()));
        }

        m_isLoading = false;
        emit loadingChanged();
    } else {
        std::cout << "Request not ready yet, checking again in 100ms" << std::endl;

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
            std::cout << "Loaded service: " << service.toStdString() << " with methods: " << methods.join(", ").toStdString() << std::endl;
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
    std::cout << "Getting methods for service: " << service.toStdString() << " found: " << methods.join(", ").toStdString() << std::endl;
    return methods;
}

void RequestManager::setGrpcService(const QString& service) {
    std::cout << "Setting gRPC service to: " << service.toStdString() << std::endl;
    if (m_currentGrpcService != service) {
        m_currentGrpcService = service;
        if (m_grpcHandler) {
            try {
                m_grpcHandler->setService(std::string(service.toUtf8().constData()));
                QStringList methods = m_grpcHandler->getServiceMethods(std::string(service.toUtf8().constData()));
                m_grpcServiceMethods[service] = methods;
                std::cout << "Updated methods for service " << service.toStdString() << ": " << methods.join(", ").toStdString() << std::endl;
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
    } else if (format == "PDF") {
        emit errorOccurred("PDF export not implemented yet");
    }
    
    file.close();
    emit exportCompleted();
}

void RequestManager::clearMessages() {
    emit messagesCleared();
}

// Streaming implementation
void RequestManager::startGrpcServerStreaming(const QString& requestBody) {
    if (!m_grpcHandler) {
        emit errorOccurred("gRPC handler not available");
        return;
    }
    
    if (m_grpcStreamingActive) {
        emit errorOccurred("gRPC streaming already active");
        return;
    }
    
    try {
        m_isLoading = true;
        emit loadingChanged();
        m_grpcStreamingActive = true;
        emit grpcStreamingActiveChanged();
        
        // Prepare config
        RequestConfig config;
        config.body = std::string(requestBody.toUtf8().constData());
        config.timeout = std::chrono::milliseconds(30000); // 30 second timeout
        
        // Connect signals if not already connected
        connectGrpcStreamingSignals();
        
        m_grpcHandler->startServerStreaming(config);
    } catch (const std::exception& e) {
        m_isLoading = false;
        emit loadingChanged();
        m_grpcStreamingActive = false;
        emit grpcStreamingActiveChanged();
        emit errorOccurred("Failed to start server streaming: " + QString::fromStdString(e.what()));
    }
}

void RequestManager::startGrpcClientStreaming() {
    if (!m_grpcHandler) {
        emit errorOccurred("gRPC handler not available");
        return;
    }
    
    if (m_grpcStreamingActive) {
        emit errorOccurred("gRPC streaming already active");
        return;
    }
    
    try {
        m_isLoading = true;
        emit loadingChanged();
        m_grpcStreamingActive = true;
        emit grpcStreamingActiveChanged();
        
        // Prepare config
        RequestConfig config;
        config.timeout = std::chrono::milliseconds(30000); // 30 second timeout
        
        // Connect signals if not already connected
        connectGrpcStreamingSignals();
        
        m_grpcHandler->startClientStreaming(config);
    } catch (const std::exception& e) {
        m_isLoading = false;
        emit loadingChanged();
        m_grpcStreamingActive = false;
        emit grpcStreamingActiveChanged();
        emit errorOccurred("Failed to start client streaming: " + QString::fromStdString(e.what()));
    }
}

void RequestManager::startGrpcBidirectionalStreaming() {
    if (!m_grpcHandler) {
        emit errorOccurred("gRPC handler not available");
        return;
    }
    
    if (m_grpcStreamingActive) {
        emit errorOccurred("gRPC streaming already active");
        return;
    }
    
    try {
        m_isLoading = true;
        emit loadingChanged();
        m_grpcStreamingActive = true;
        emit grpcStreamingActiveChanged();
        
        // Prepare config
        RequestConfig config;
        config.timeout = std::chrono::milliseconds(30000); // 30 second timeout
        
        // Connect signals if not already connected
        connectGrpcStreamingSignals();
        
        m_grpcHandler->startBidirectionalStreaming(config);
    } catch (const std::exception& e) {
        m_isLoading = false;
        emit loadingChanged();
        m_grpcStreamingActive = false;
        emit grpcStreamingActiveChanged();
        emit errorOccurred("Failed to start bidirectional streaming: " + QString::fromStdString(e.what()));
    }
}

void RequestManager::sendGrpcStreamMessage(const QString& message) {
    if (!m_grpcHandler) {
        emit errorOccurred("gRPC handler not available");
        return;
    }
    
    if (!m_grpcStreamingActive) {
        emit errorOccurred("No active gRPC stream");
        return;
    }
    
    try {
        m_grpcHandler->sendStreamMessage(std::string(message.toUtf8().constData()));
        emit messageSent(message);
    } catch (const std::exception& e) {
        emit errorOccurred("Failed to send stream message: " + QString::fromStdString(e.what()));
    }
}

void RequestManager::finishGrpcClientStream() {
    if (!m_grpcHandler) {
        emit errorOccurred("gRPC handler not available");
        return;
    }
    
    try {
        m_grpcHandler->finishClientStream();
    } catch (const std::exception& e) {
        emit errorOccurred("Failed to finish client stream: " + QString::fromStdString(e.what()));
    }
}

void RequestManager::cancelGrpcStream() {
    if (!m_grpcHandler) {
        emit errorOccurred("gRPC handler not available");
        return;
    }
    
    try {
        m_grpcHandler->cancelStream();
        m_isLoading = false;
        emit loadingChanged();
        m_grpcStreamingActive = false;
        emit grpcStreamingActiveChanged();
    } catch (const std::exception& e) {
        emit errorOccurred("Failed to cancel stream: " + QString::fromStdString(e.what()));
    }
}

QString RequestManager::getMethodStreamType(const QString& service, const QString& method) const {
    if (!m_grpcHandler) {
        return "🔄 Unary";
    }
    
    try {
        return m_grpcHandler->getMethodStreamTypeString(std::string(service.toUtf8().constData()), std::string(method.toUtf8().constData()));
    } catch (const std::exception& e) {
        std::cout << "Failed to get method stream type: " << e.what() << std::endl;
        return "🔄 Unary";
    }
}

QString RequestManager::getCurrentMethodStreamType() const {
    if (m_currentGrpcService.isEmpty() || m_currentGrpcMethod.isEmpty()) {
        return "🔄 Unary";
    }
    
    return getMethodStreamType(m_currentGrpcService, m_currentGrpcMethod);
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

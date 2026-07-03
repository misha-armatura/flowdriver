// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "controllers/grpc_controller.hpp"
#include "core/error.hpp"
#include "support/controller_utils.hpp"

#include <QFile>

namespace flowdriver::ui {

GrpcController::GrpcController(QObject* parent)
    : QObject(parent)
    , m_handler(this) {
    connectStreamingSignals();
}

void GrpcController::setEndpoint(const QString& endpoint) {
    if (m_endpoint == endpoint) {
        return;
    }
    m_endpoint = endpoint;
    m_handler.setEndpoint(toStdString(endpoint));
    emit endpointChanged();
}

void GrpcController::setUseSSL(bool use) {
    if (m_useSsl == use) {
        return;
    }
    m_useSsl = use;
    m_handler.setUseSSL(use);
    emit useSSLChanged();
}

void GrpcController::setProtoFilePath(const QString& path) {
    if (m_protoFilePath == path) {
        return;
    }
    m_protoFilePath = path;
    emit protoFilePathChanged();
    if (!path.isEmpty()) {
        loadProtoFile(path);
    }
}

void GrpcController::setAuthModel(AuthModel* model) {
    if (m_authModel == model) {
        return;
    }
    m_authModel = model;
    emit authModelChanged();
}

void GrpcController::loadProtoFile(const QString& path) {
    try {
        m_handler.loadProtoFile(toStdString(path));
        m_services = m_handler.getAvailableServices();
        m_serviceMethods.clear();
        for (const auto& service : m_services) {
            m_serviceMethods[service] = m_handler.getServiceMethods(toStdString(service));
        }
        if (!m_services.isEmpty()) {
            setService(m_services.first());
        }
        emit servicesChanged();
        emit methodsChanged();
    } catch (const Error& e) {
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

void GrpcController::loadServerReflection() {
    try {
        applyAuthAndSsl();
        m_handler.loadServerReflection();
        m_services = m_handler.getAvailableServices();
        m_serviceMethods.clear();
        for (const auto& service : m_services) {
            m_serviceMethods[service] = m_handler.getServiceMethods(toStdString(service));
        }
        if (!m_services.isEmpty()) {
            m_currentService.clear();
            setService(m_services.first());
        }
        m_protoFilePath.clear();
        emit protoFilePathChanged();
        emit servicesChanged();
        emit methodsChanged();
    } catch (const Error& e) {
        emit errorOccurred(QString::fromStdString(e.what()));
    } catch (const std::exception& e) {
        emit errorOccurred(QString("gRPC reflection failed: %1").arg(e.what()));
    }
}

void GrpcController::setService(const QString& service) {
    if (m_currentService == service) {
        return;
    }
    try {
        m_currentService = service;
        m_handler.setService(toStdString(service));
        m_serviceMethods[service] = m_handler.getServiceMethods(toStdString(service));
        emit methodsChanged();
        emit currentMethodStreamTypeChanged();
    } catch (const Error& e) {
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

void GrpcController::setMethod(const QString& method) {
    if (m_currentMethod == method) {
        return;
    }
    try {
        m_currentMethod = method;
        m_handler.setMethod(toStdString(method));
        emit currentMethodStreamTypeChanged();
    } catch (const Error& e) {
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

QStringList GrpcController::getMethods(const QString& service) const {
    return m_serviceMethods.value(service, {});
}

QString GrpcController::getMethodStreamType(const QString& service, const QString& method) const {
    return m_handler.getMethodStreamTypeString(toStdString(service), toStdString(method));
}

void GrpcController::setSslPem(const QString& rootCertPem, const QString& clientCertPem,
                               const QString& clientKeyPem) {
    m_rootCertPem = rootCertPem;
    m_clientCertPem = clientCertPem;
    m_clientKeyPem = clientKeyPem;
    if (m_useSsl) {
        m_handler.setSslCredentials(toStdString(m_rootCertPem),
                                    toStdString(m_clientCertPem),
                                    toStdString(m_clientKeyPem));
    }
}

void GrpcController::applyCertificateProfile(const QVariantMap& profile) {
    auto readPem = [](const QString& path) -> QString {
        if (path.trimmed().isEmpty()) {
            return {};
        }
        QFile file(path);
        if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
            return {};
        }
        return QString::fromUtf8(file.readAll());
    };

    m_rootCertPem = readPem(profile.value("rootCaPath").toString());
    m_clientCertPem = readPem(profile.value("clientCertPath").toString());
    m_clientKeyPem = readPem(profile.value("clientKeyPath").toString());
    setUseSSL(true);
    m_handler.setSslCredentials(toStdString(m_rootCertPem),
                                toStdString(m_clientCertPem),
                                toStdString(m_clientKeyPem));
}

void GrpcController::executeUnary(const QString& requestBody) {
    if (m_isLoading) {
        emit errorOccurred("Request already in progress");
        return;
    }
    if (!unaryMethodSelected()) {
        emit errorOccurred("Selected gRPC method is streaming. Use the stream controls.");
        return;
    }

    try {
        m_isLoading = true;
        emit loadingChanged();
        applyAuthAndSsl();
        const RequestResult result = m_handler.execute(makeConfig(requestBody));
        const QVariantMap response = resultToVariantMap(result);
        if (result.statusCode != 200 && !result.error.empty()) {
            emit errorOccurred(QString::fromStdString(result.error));
        }
        emit responseReceived(response);
    } catch (const Error& e) {
        emit errorOccurred(QString::fromStdString(e.what()));
    } catch (const std::exception& e) {
        emit errorOccurred(QString("Unexpected error: %1").arg(e.what()));
    }

    m_isLoading = false;
    emit loadingChanged();
}

void GrpcController::startServerStreaming(const QString& requestBody) {
    try {
        applyAuthAndSsl();
        setStreamingActive(true);
        m_handler.startServerStreaming(makeConfig(requestBody));
    } catch (const Error& e) {
        setStreamingActive(false);
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

void GrpcController::startClientStreaming() {
    try {
        applyAuthAndSsl();
        setStreamingActive(true);
        m_handler.startClientStreaming(makeConfig("{}"));
    } catch (const Error& e) {
        setStreamingActive(false);
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

void GrpcController::startBidirectionalStreaming() {
    try {
        applyAuthAndSsl();
        setStreamingActive(true);
        m_handler.startBidirectionalStreaming(makeConfig("{}"));
    } catch (const Error& e) {
        setStreamingActive(false);
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

void GrpcController::sendStreamMessage(const QString& message) {
    m_handler.sendStreamMessage(toStdString(message));
}

void GrpcController::finishClientStream() {
    m_handler.finishClientStream();
}

void GrpcController::cancelStream() {
    m_handler.cancelStream();
    setStreamingActive(false);
}

QString GrpcController::currentMethodStreamType() const {
    if (m_currentService.isEmpty() || m_currentMethod.isEmpty()) {
        return "Unary";
    }
    return getMethodStreamType(m_currentService, m_currentMethod);
}

bool GrpcController::unaryMethodSelected() const {
    if (m_currentService.isEmpty() || m_currentMethod.isEmpty()) {
        return true;
    }
    return m_handler.getMethodStreamType(toStdString(m_currentService),
                                         toStdString(m_currentMethod)) == GrpcStreamType::UNARY;
}

RequestConfig GrpcController::makeConfig(const QString& body) const {
    RequestConfig config;
    config.url = toStdString(m_endpoint);
    config.body = body.isEmpty() ? "{}" : toStdString(body);
    config.timeout = std::chrono::milliseconds(3000);
    return config;
}

void GrpcController::applyAuthAndSsl() {
    if (m_endpoint.isEmpty()) {
        throw Error(ErrorCode::INVALID_ARGUMENT, "gRPC endpoint is empty");
    }
    m_handler.setEndpoint(toStdString(m_endpoint));
    m_handler.setUseSSL(m_useSsl);
    if (m_authModel) {
        m_handler.setAuthMetadata(m_authModel->getAuthHeaders());
    }
    if (m_useSsl) {
        m_handler.setSslCredentials(toStdString(m_rootCertPem),
                                    toStdString(m_clientCertPem),
                                    toStdString(m_clientKeyPem));
    }
}

void GrpcController::connectStreamingSignals() {
    connect(&m_handler, &GrpcHandler::streamMessageReceived,
            this, &GrpcController::streamMessageReceived, Qt::UniqueConnection);
    connect(&m_handler, &GrpcHandler::streamFinished,
            this, &GrpcController::handleStreamFinished, Qt::UniqueConnection);
    connect(&m_handler, &GrpcHandler::streamError,
            this, &GrpcController::handleStreamError, Qt::UniqueConnection);
}

void GrpcController::handleStreamFinished() {
    setStreamingActive(false);
    emit streamFinished();
}

void GrpcController::handleStreamError(const QString& error) {
    setStreamingActive(false);
    emit errorOccurred(error);
}

void GrpcController::setStreamingActive(bool active) {
    if (m_streamingActive == active) {
        return;
    }
    m_streamingActive = active;
    emit streamingActiveChanged();
}

} // namespace flowdriver::ui

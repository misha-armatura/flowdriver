// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "controllers/websocket_controller.hpp"
#include "core/error.hpp"
#include "support/controller_utils.hpp"

namespace flowdriver::ui {

WebSocketController::WebSocketController(QObject* parent)
    : QObject(parent)
    , m_handler(this) {
    connect(&m_handler, &WebSocketHandler::connected, this, [this] {
        m_isLoading = false;
        m_isConnected = true;
        emit loadingChanged();
        emit connectionStatusChanged();
        emit connected();
    });
    connect(&m_handler, &WebSocketHandler::disconnected, this, [this] {
        m_isConnected = false;
        emit connectionStatusChanged();
        emit disconnected();
    });
    connect(&m_handler, &WebSocketHandler::messageReceived, this, [this](const std::string& message) {
        emit messageReceived(QString::fromStdString(message));
    });
    connect(&m_handler, &WebSocketHandler::errorOccurred, this, [this](const QString& error) {
        m_isLoading = false;
        emit loadingChanged();
        emit errorOccurred(error);
    });
}

void WebSocketController::setAuthModel(AuthModel* model) {
    if (m_authModel == model) {
        return;
    }
    m_authModel = model;
    emit authModelChanged();
}

void WebSocketController::connectToEndpoint(const QString& url) {
    QString finalUrl = url;
    if (!finalUrl.startsWith("ws://") && !finalUrl.startsWith("wss://")) {
        finalUrl = "ws://" + finalUrl;
    }

    try {
        RequestConfig config;
        config.url = toStdString(finalUrl);
        if (m_authModel) {
            config.headers = headersFromVariantList(m_authModel->getAuthHeaders());
        }

        m_isLoading = true;
        emit loadingChanged();
        m_handler.connect(config);
    } catch (const Error& e) {
        m_isLoading = false;
        m_isConnected = false;
        emit loadingChanged();
        emit connectionStatusChanged();
        emit errorOccurred(QString::fromStdString(e.what()));
    } catch (const std::exception& e) {
        m_isLoading = false;
        m_isConnected = false;
        emit loadingChanged();
        emit connectionStatusChanged();
        emit errorOccurred(QString("Failed to establish WebSocket connection: %1").arg(e.what()));
    }
}

void WebSocketController::disconnect() {
    m_handler.cancel();
    m_isConnected = false;
    emit connectionStatusChanged();
    emit disconnected();
}

void WebSocketController::sendMessage(const QString& message) {
    if (!m_isConnected) {
        emit errorOccurred("Not connected");
        return;
    }

    try {
        RequestConfig config;
        config.body = toStdString(message);
        config.timeout = std::chrono::milliseconds(3000);
        const auto result = m_handler.execute(config);
        if (result.statusCode == 200) {
            emit messageSent(message);
        } else {
            emit errorOccurred(QString::fromStdString(result.error));
        }
    } catch (const Error& e) {
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

void WebSocketController::applyCertificateProfile(const QVariantMap& profile) {
    try {
        m_handler.configureSsl(toStdString(profile.value("rootCaPath").toString()),
                               profile.value("insecureSkipVerify").toBool());
    } catch (const std::exception& e) {
        emit errorOccurred(QString("Failed to apply WebSocket certificate profile: %1").arg(e.what()));
    }
}

} // namespace flowdriver::ui

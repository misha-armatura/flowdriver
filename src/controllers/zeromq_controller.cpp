// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "controllers/zeromq_controller.hpp"
#include "core/error.hpp"
#include "support/controller_utils.hpp"

namespace flowdriver::ui {

ZeroMqController::ZeroMqController(QObject* parent)
    : QObject(parent)
    , m_handler(this) {
    connect(&m_handler, &ZeroMQHandler::messageReceived, this, [this](const QString& message) {
        if (m_currentRole == "REPLIER" || m_currentRole == "SUBSCRIBER" ||
            m_currentRole == "PULLER" || m_currentRole == "ROUTER") {
            emit messageReceived(message);
            QVariantMap response;
            response["body"] = message;
            response["statusCode"] = 200;
            emit responseReceived(response);
        }
    });
    connect(&m_handler, &ZeroMQHandler::errorOccurred, this, &ZeroMqController::errorOccurred);
}

void ZeroMqController::connectToEndpoint(const QString& endpoint, const QString& pattern,
                                         const QString& role) {
    try {
        m_handler.configure(convertPattern(pattern), convertRole(role), toStdString(endpoint));
        m_currentRole = role;
        m_isConnected = true;
        emit currentRoleChanged();
        emit connectionStatusChanged();
        emit connected();
    } catch (const Error& e) {
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

void ZeroMqController::disconnect() {
    m_handler.cancel();
    m_isConnected = false;
    emit connectionStatusChanged();
    emit disconnected();
}

void ZeroMqController::sendMessage(const QString& endpoint, const QString& role, const QString& body) {
    if (!m_isConnected) {
        emit errorOccurred("Not connected");
        return;
    }

    try {
        RequestConfig config;
        config.method = "SEND";
        config.url = toStdString(endpoint);
        config.body = toStdString(body);
        emit messageSent(body);

        const auto result = m_handler.execute(config);
        if (!result.body.empty() && role == "REQUESTER") {
            QVariantMap response = resultToVariantMap(result);
            emit responseReceived(response);
            emit messageReceived(QString::fromStdString(result.body));
        }
    } catch (const Error& e) {
        m_isConnected = false;
        emit connectionStatusChanged();
        emit errorOccurred(QString::fromStdString(e.what()));
    }
}

ZeroMQHandler::Pattern ZeroMqController::convertPattern(const QString& pattern) {
    if (pattern == "REQ-REP") return ZeroMQHandler::Pattern::REQ_REP;
    if (pattern == "PUB-SUB") return ZeroMQHandler::Pattern::PUB_SUB;
    if (pattern == "PUSH-PULL") return ZeroMQHandler::Pattern::PUSH_PULL;
    if (pattern == "DEALER-ROUTER") return ZeroMQHandler::Pattern::DEALER_ROUTER;
    throw Error(ErrorCode::INVALID_CONFIG, "Invalid ZeroMQ pattern");
}

ZeroMQHandler::Role ZeroMqController::convertRole(const QString& role) {
    if (role == "REQUESTER") return ZeroMQHandler::Role::REQUESTER;
    if (role == "REPLIER") return ZeroMQHandler::Role::REPLIER;
    if (role == "PUBLISHER") return ZeroMQHandler::Role::PUBLISHER;
    if (role == "SUBSCRIBER") return ZeroMQHandler::Role::SUBSCRIBER;
    if (role == "PUSHER") return ZeroMQHandler::Role::PUSHER;
    if (role == "PULLER") return ZeroMQHandler::Role::PULLER;
    if (role == "DEALER") return ZeroMQHandler::Role::DEALER;
    if (role == "ROUTER") return ZeroMQHandler::Role::ROUTER;
    throw Error(ErrorCode::INVALID_CONFIG, "Invalid ZeroMQ role");
}

} // namespace flowdriver::ui

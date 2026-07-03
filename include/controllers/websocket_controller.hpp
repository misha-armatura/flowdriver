// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include "core/websocket_handler.hpp"
#include "models/auth_model.hpp"

#include <QObject>
#include <QVariantMap>

namespace flowdriver::ui {

class WebSocketController : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isConnected READ isConnected NOTIFY connectionStatusChanged)
    Q_PROPERTY(bool isLoading READ isLoading NOTIFY loadingChanged)
    Q_PROPERTY(AuthModel* authModel READ authModel WRITE setAuthModel NOTIFY authModelChanged)

public:
    explicit WebSocketController(QObject* parent = nullptr);

    bool isConnected() const { return m_isConnected; }
    bool isLoading() const { return m_isLoading; }
    AuthModel* authModel() const { return m_authModel; }
    void setAuthModel(AuthModel* model);

    Q_INVOKABLE void connectToEndpoint(const QString& url);
    Q_INVOKABLE void disconnect();
    Q_INVOKABLE void sendMessage(const QString& message);
    Q_INVOKABLE void applyCertificateProfile(const QVariantMap& profile);

signals:
    void loadingChanged();
    void connectionStatusChanged();
    void authModelChanged();
    void connected();
    void disconnected();
    void messageSent(const QString& message);
    void messageReceived(const QString& message);
    void errorOccurred(const QString& error);

private:
    bool m_isConnected{false};
    bool m_isLoading{false};
    AuthModel* m_authModel{nullptr};
    WebSocketHandler m_handler;
};

} // namespace flowdriver::ui

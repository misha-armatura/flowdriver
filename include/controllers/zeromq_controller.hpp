// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include "core/zeromq_handler.hpp"

#include <QObject>

namespace flowdriver::ui {

class ZeroMqController : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isConnected READ isConnected NOTIFY connectionStatusChanged)
    Q_PROPERTY(bool isLoading READ isLoading NOTIFY loadingChanged)
    Q_PROPERTY(QString currentRole READ currentRole NOTIFY currentRoleChanged)

public:
    explicit ZeroMqController(QObject* parent = nullptr);

    bool isConnected() const { return m_isConnected; }
    bool isLoading() const { return m_isLoading; }
    QString currentRole() const { return m_currentRole; }

    Q_INVOKABLE void connectToEndpoint(const QString& endpoint, const QString& pattern,
                                       const QString& role);
    Q_INVOKABLE void disconnect();
    Q_INVOKABLE void sendMessage(const QString& endpoint, const QString& role,
                                 const QString& body);

signals:
    void loadingChanged();
    void connectionStatusChanged();
    void currentRoleChanged();
    void connected();
    void disconnected();
    void messageSent(const QString& message);
    void messageReceived(const QString& message);
    void responseReceived(const QVariantMap& response);
    void errorOccurred(const QString& error);

private:
    static ZeroMQHandler::Pattern convertPattern(const QString& pattern);
    static ZeroMQHandler::Role convertRole(const QString& role);

    bool m_isConnected{false};
    bool m_isLoading{false};
    QString m_currentRole{"REQUESTER"};
    ZeroMQHandler m_handler;
};

} // namespace flowdriver::ui

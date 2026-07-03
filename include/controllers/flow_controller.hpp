// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include "stores/context_store.hpp"
#include "models/exchange_timeline_model.hpp"
#include "controllers/graphql_controller.hpp"
#include "controllers/grpc_controller.hpp"
#include "controllers/rest_controller.hpp"
#include "controllers/websocket_controller.hpp"
#include "controllers/zeromq_controller.hpp"

#include <QObject>
#include <QVariantList>
#include <QVariantMap>

namespace flowdriver::ui {

class FlowController : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString currentProtocol READ currentProtocol WRITE setCurrentProtocol NOTIFY currentProtocolChanged)
    Q_PROPERTY(QString currentViewFilter READ currentViewFilter WRITE setCurrentViewFilter NOTIFY currentViewFilterChanged)
    Q_PROPERTY(bool captureEnabled READ captureEnabled WRITE setCaptureEnabled NOTIFY captureEnabledChanged)
    Q_PROPERTY(ExchangeTimelineModel* timelineModel READ timelineModel CONSTANT)

public:
    explicit FlowController(QObject* parent = nullptr);

    QString currentProtocol() const;
    void setCurrentProtocol(const QString& protocol);
    QString currentViewFilter() const;
    void setCurrentViewFilter(const QString& filter);
    bool captureEnabled() const;
    void setCaptureEnabled(bool enabled);
    ExchangeTimelineModel* timelineModel();

    void attach(RestController* rest, GraphqlController* graphql, GrpcController* grpc,
                WebSocketController* webSocket, ZeroMqController* zeroMq);
    void setContextStore(ContextStore* contextStore);

    Q_INVOKABLE void clearTimeline();
    Q_INVOKABLE QVariantList timelineEvents() const;
    Q_INVOKABLE void restoreTimeline(const QVariantList& events);
    Q_INVOKABLE void selectExchange(int index);
    Q_INVOKABLE void executeRest(const QString& method, const QString& url,
                                 const QVariantList& headers, const QString& body,
                                 const QString& queryString);
    Q_INVOKABLE void executeGraphql(const QString& endpoint, const QString& query,
                                  const QString& variables, const QVariantList& headers);
    Q_INVOKABLE void executeGrpcUnary(const QString& requestBody);
    Q_INVOKABLE void startGrpcStream(const QString& requestBody);
    Q_INVOKABLE void sendGrpcStreamMessage(const QString& message);
    Q_INVOKABLE void finishGrpcStream();
    Q_INVOKABLE void cancelGrpcStream();
    Q_INVOKABLE void connectWebSocket(const QString& endpoint);
    Q_INVOKABLE void disconnectWebSocket();
    Q_INVOKABLE void sendWebSocketMessage(const QString& message);
    Q_INVOKABLE void connectZeroMq(const QString& endpoint, const QString& pattern, const QString& role);
    Q_INVOKABLE void disconnectZeroMq();
    Q_INVOKABLE void sendZeroMqMessage(const QString& endpoint, const QString& role, const QString& message);

signals:
    void currentProtocolChanged();
    void currentViewFilterChanged();
    void captureEnabledChanged();
    void errorOccurred(const QString& error);

private:
    void connectSignals();
    void addEvent(const QString& protocol, const QString& direction, const QString& title,
                  const QString& status, const QString& payload = {},
                  const QVariantList& headers = {}, const QVariantMap& metadata = {},
                  const QString& error = {}, int durationMs = 0, int sizeBytes = -1);
    void addEvent(int eventId, const QString& protocol, const QString& direction, const QString& title,
                  const QString& status, const QString& payload = {},
                  const QVariantList& headers = {}, const QVariantMap& metadata = {},
                  const QString& error = {}, int durationMs = 0, int sizeBytes = -1);
    void updateEvent(int eventId, const QString& protocol, const QString& direction, const QString& title,
                     const QString& status, const QString& payload = {},
                     const QVariantList& headers = {}, const QVariantMap& metadata = {},
                     const QString& error = {}, int durationMs = 0, int sizeBytes = -1);
    static QVariantList responseHeaders(const QVariantMap& response);
    static QString responsePayload(const QVariantMap& response);
    static int responseDuration(const QVariantMap& response);
    static int responseSize(const QVariantMap& response, const QString& payload);
    static QString responseStatus(const QVariantMap& response);
    static QString httpErrorText(const QString& status);
    bool resolveForDispatch(const QString& source, QString* resolved, QStringList* missing) const;

    QString m_currentProtocol{"REST"};
    QString m_currentViewFilter{"All"};
    bool m_captureEnabled{true};
    ExchangeTimelineModel m_timelineModel;
    RestController* m_rest{nullptr};
    GraphqlController* m_graphql{nullptr};
    GrpcController* m_grpc{nullptr};
    WebSocketController* m_webSocket{nullptr};
    ZeroMqController* m_zeroMq{nullptr};
    ContextStore* m_contextStore{nullptr};
    QString m_pendingRestTitle;
    int m_pendingRestEventId{-1};
    QVariantList m_pendingRestHeaders;
    QVariantMap m_pendingRestMetadata;
    QString m_pendingRestPayload;
    QString m_pendingGraphqlTitle;
    int m_pendingGraphqlEventId{-1};
    QVariantList m_pendingGraphqlHeaders;
    QVariantMap m_pendingGraphqlMetadata;
    QString m_pendingGraphqlPayload;
    int m_nextExchangeId{1};
};

} // namespace flowdriver::ui

// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "controllers/flow_controller.hpp"

namespace flowdriver::ui {

FlowController::FlowController(QObject* parent)
    : QObject(parent)
    , m_timelineModel(this) {}

QString FlowController::currentProtocol() const {
    return m_currentProtocol;
}

void FlowController::setCurrentProtocol(const QString& protocol) {
    if (m_currentProtocol == protocol) {
        return;
    }
    m_currentProtocol = protocol;
    emit currentProtocolChanged();
}

QString FlowController::currentViewFilter() const {
    return m_currentViewFilter;
}

void FlowController::setCurrentViewFilter(const QString& filter) {
    const QString normalized = filter.isEmpty() ? QStringLiteral("All") : filter;
    if (m_currentViewFilter == normalized) {
        return;
    }
    m_currentViewFilter = normalized;
    m_timelineModel.setFilter(normalized);
    emit currentViewFilterChanged();
}

bool FlowController::captureEnabled() const {
    return m_captureEnabled;
}

void FlowController::setCaptureEnabled(bool enabled) {
    if (m_captureEnabled == enabled) {
        return;
    }
    m_captureEnabled = enabled;
    emit captureEnabledChanged();
}

ExchangeTimelineModel* FlowController::timelineModel() {
    return &m_timelineModel;
}

void FlowController::attach(RestController* rest, GraphqlController* graphql, GrpcController* grpc,
                            WebSocketController* webSocket, ZeroMqController* zeroMq) {
    m_rest = rest;
    m_graphql = graphql;
    m_grpc = grpc;
    m_webSocket = webSocket;
    m_zeroMq = zeroMq;
    connectSignals();
}

void FlowController::setContextStore(ContextStore* contextStore) {
    m_contextStore = contextStore;
}

void FlowController::clearTimeline() {
    m_timelineModel.clear();
}

QVariantList FlowController::timelineEvents() const {
    return m_timelineModel.allEvents();
}

void FlowController::restoreTimeline(const QVariantList& events) {
    m_timelineModel.replaceEvents(events);
}

void FlowController::selectExchange(int index) {
    m_timelineModel.setSelectedIndex(index);
}

void FlowController::executeRest(const QString& method, const QString& url,
                                 const QVariantList& headers, const QString& body,
                                 const QString& queryString) {
    if (!m_rest) return;
    QString resolvedUrl;
    QString resolvedBody;
    QString resolvedQuery;
    QStringList missing;
    if (!resolveForDispatch(url, &resolvedUrl, &missing) ||
        !resolveForDispatch(body, &resolvedBody, &missing) ||
        !resolveForDispatch(queryString, &resolvedQuery, &missing)) {
        emit errorOccurred("Missing context variable: " + missing.join(", "));
        return;
    }

    m_pendingRestEventId = m_nextExchangeId++;
    m_pendingRestTitle = method + " " + resolvedUrl;
    m_pendingRestHeaders = headers;
    m_pendingRestPayload = resolvedBody;
    m_pendingRestMetadata = {};
    if (!resolvedQuery.isEmpty()) {
        m_pendingRestMetadata["query"] = resolvedQuery;
    }
    if (m_contextStore) {
        m_pendingRestMetadata["contextName"] = m_contextStore->activeContextName();
        m_pendingRestMetadata["resolvedUrl"] = resolvedUrl;
    }
    addEvent(m_pendingRestEventId, "REST", "exchange", m_pendingRestTitle, "pending", resolvedBody,
             headers, m_pendingRestMetadata);
    m_rest->executeRequestWithQuery(method, resolvedUrl, headers, resolvedBody, resolvedQuery);
}

void FlowController::executeGraphql(const QString& endpoint, const QString& query,
                                    const QString& variables, const QVariantList& headers) {
    if (!m_graphql) return;
    QString resolvedEndpoint;
    QString resolvedQuery;
    QString resolvedVariables;
    QStringList missing;
    if (!resolveForDispatch(endpoint, &resolvedEndpoint, &missing) ||
        !resolveForDispatch(query, &resolvedQuery, &missing) ||
        !resolveForDispatch(variables, &resolvedVariables, &missing)) {
        emit errorOccurred("Missing context variable: " + missing.join(", "));
        return;
    }

    m_pendingGraphqlEventId = m_nextExchangeId++;
    m_pendingGraphqlTitle = "GraphQL " + resolvedEndpoint;
    m_pendingGraphqlHeaders = headers;
    m_pendingGraphqlPayload = resolvedQuery;
    m_pendingGraphqlMetadata = {};
    if (!resolvedVariables.trimmed().isEmpty()) {
        m_pendingGraphqlMetadata["variables"] = resolvedVariables;
    }
    if (m_contextStore) {
        m_pendingGraphqlMetadata["contextName"] = m_contextStore->activeContextName();
        m_pendingGraphqlMetadata["resolvedEndpoint"] = resolvedEndpoint;
    }
    addEvent(m_pendingGraphqlEventId, "GraphQL", "exchange", m_pendingGraphqlTitle, "pending", resolvedQuery,
             headers, m_pendingGraphqlMetadata);
    m_graphql->executeQuery(resolvedEndpoint, resolvedQuery, resolvedVariables, headers);
}

void FlowController::executeGrpcUnary(const QString& requestBody) {
    if (!m_grpc) return;
    QString resolvedEndpoint;
    QString resolvedBody;
    QStringList missing;
    if (!resolveForDispatch(m_grpc->endpoint(), &resolvedEndpoint, &missing) ||
        !resolveForDispatch(requestBody, &resolvedBody, &missing)) {
        emit errorOccurred("Missing context variable: " + missing.join(", "));
        return;
    }
    m_grpc->setEndpoint(resolvedEndpoint);
    addEvent("gRPC", "out", "Invoke unary", "pending", resolvedBody);
    m_grpc->executeUnary(resolvedBody);
}

void FlowController::startGrpcStream(const QString& requestBody) {
    if (!m_grpc) return;
    QString resolvedEndpoint;
    QString resolvedBody;
    QStringList missing;
    if (!resolveForDispatch(m_grpc->endpoint(), &resolvedEndpoint, &missing) ||
        !resolveForDispatch(requestBody, &resolvedBody, &missing)) {
        emit errorOccurred("Missing context variable: " + missing.join(", "));
        return;
    }
    m_grpc->setEndpoint(resolvedEndpoint);
    addEvent("gRPC", "out", "Start stream", "starting", resolvedBody);
    const QString streamType = m_grpc->currentMethodStreamType();
    if (streamType.contains("Server")) {
        m_grpc->startServerStreaming(resolvedBody);
    } else if (streamType.contains("Client")) {
        m_grpc->startClientStreaming();
    } else {
        m_grpc->startBidirectionalStreaming();
    }
}

void FlowController::sendGrpcStreamMessage(const QString& message) {
    if (!m_grpc) return;
    QString resolvedMessage;
    QStringList missing;
    if (!resolveForDispatch(message, &resolvedMessage, &missing)) {
        emit errorOccurred("Missing context variable: " + missing.join(", "));
        return;
    }
    addEvent("gRPC", "out", "Stream message", "sent", resolvedMessage);
    m_grpc->sendStreamMessage(resolvedMessage);
}

void FlowController::finishGrpcStream() {
    if (!m_grpc) return;
    addEvent("gRPC", "out", "Finish stream", "finishing");
    m_grpc->finishClientStream();
}

void FlowController::cancelGrpcStream() {
    if (!m_grpc) return;
    addEvent("gRPC", "out", "Cancel stream", "cancelled");
    m_grpc->cancelStream();
}

void FlowController::connectWebSocket(const QString& endpoint) {
    if (!m_webSocket) return;
    QString resolvedEndpoint;
    QStringList missing;
    if (!resolveForDispatch(endpoint, &resolvedEndpoint, &missing)) {
        emit errorOccurred("Missing context variable: " + missing.join(", "));
        return;
    }
    QVariantMap metadata;
    if (m_contextStore) {
        metadata["contextName"] = m_contextStore->activeContextName();
        metadata["resolvedEndpoint"] = resolvedEndpoint;
    }
    addEvent("WebSocket", "out", "Connect " + resolvedEndpoint, "pending", {}, {}, metadata);
    m_webSocket->connectToEndpoint(resolvedEndpoint);
}

void FlowController::disconnectWebSocket() {
    if (!m_webSocket) return;
    addEvent("WebSocket", "out", "Disconnect", "closing");
    m_webSocket->disconnect();
}

void FlowController::sendWebSocketMessage(const QString& message) {
    if (!m_webSocket) return;
    QString resolvedMessage;
    QStringList missing;
    if (!resolveForDispatch(message, &resolvedMessage, &missing)) {
        emit errorOccurred("Missing context variable: " + missing.join(", "));
        return;
    }
    addEvent("WebSocket", "out", "Send frame", "sent", resolvedMessage);
    m_webSocket->sendMessage(resolvedMessage);
}

void FlowController::connectZeroMq(const QString& endpoint, const QString& pattern, const QString& role) {
    if (!m_zeroMq) return;
    QString resolvedEndpoint;
    QStringList missing;
    if (!resolveForDispatch(endpoint, &resolvedEndpoint, &missing)) {
        emit errorOccurred("Missing context variable: " + missing.join(", "));
        return;
    }
    QVariantMap metadata;
    metadata["pattern"] = pattern;
    metadata["role"] = role;
    if (m_contextStore) {
        metadata["contextName"] = m_contextStore->activeContextName();
        metadata["resolvedEndpoint"] = resolvedEndpoint;
    }
    addEvent("ZeroMQ", "out", "Connect " + resolvedEndpoint, "pending", {}, {}, metadata);
    m_zeroMq->connectToEndpoint(resolvedEndpoint, pattern, role);
}

void FlowController::disconnectZeroMq() {
    if (!m_zeroMq) return;
    addEvent("ZeroMQ", "out", "Disconnect", "closing");
    m_zeroMq->disconnect();
}

void FlowController::sendZeroMqMessage(const QString& endpoint, const QString& role, const QString& message) {
    if (!m_zeroMq) return;
    QString resolvedEndpoint;
    QString resolvedMessage;
    QStringList missing;
    if (!resolveForDispatch(endpoint, &resolvedEndpoint, &missing) ||
        !resolveForDispatch(message, &resolvedMessage, &missing)) {
        emit errorOccurred("Missing context variable: " + missing.join(", "));
        return;
    }
    QVariantMap metadata;
    metadata["role"] = role;
    if (m_contextStore) {
        metadata["contextName"] = m_contextStore->activeContextName();
        metadata["resolvedEndpoint"] = resolvedEndpoint;
    }
    addEvent("ZeroMQ", "out", "Send frame", "sent", resolvedMessage, {}, metadata);
    m_zeroMq->sendMessage(resolvedEndpoint, role, resolvedMessage);
}

void FlowController::connectSignals() {
    if (m_rest) {
        connect(m_rest, &RestController::responseReceived, this, [this](const QVariantMap& response) {
            const QString payload = responsePayload(response);
            const QString status = responseStatus(response);
            QVariantMap metadata = m_pendingRestMetadata;
            if (!m_pendingRestPayload.isEmpty()) {
                metadata["requestBody"] = m_pendingRestPayload;
            }
            const QString title = m_pendingRestTitle.isEmpty() ? QStringLiteral("HTTP request") : m_pendingRestTitle;
            if (m_pendingRestEventId >= 0) {
                updateEvent(m_pendingRestEventId, "REST", "exchange", title, status, payload,
                            responseHeaders(response), metadata, httpErrorText(status),
                            responseDuration(response), responseSize(response, payload));
            } else {
                addEvent("REST", "exchange", title, status, payload, responseHeaders(response), metadata,
                         httpErrorText(status), responseDuration(response), responseSize(response, payload));
            }
            m_pendingRestEventId = -1;
            m_pendingRestTitle.clear();
            m_pendingRestHeaders.clear();
            m_pendingRestPayload.clear();
            m_pendingRestMetadata.clear();
        });
        connect(m_rest, &RestController::errorOccurred, this, [this](const QString& error) {
            const QString title = m_pendingRestTitle.isEmpty() ? QStringLiteral("Request failed") : m_pendingRestTitle;
            if (m_pendingRestEventId >= 0) {
                updateEvent(m_pendingRestEventId, "REST", "error", title, "error", {}, m_pendingRestHeaders,
                            m_pendingRestMetadata, error);
            } else {
                addEvent("REST", "error", title, "error", {}, m_pendingRestHeaders, m_pendingRestMetadata, error);
            }
            m_pendingRestEventId = -1;
            m_pendingRestTitle.clear();
            m_pendingRestHeaders.clear();
            m_pendingRestPayload.clear();
            m_pendingRestMetadata.clear();
            emit errorOccurred(error);
        });
    }

    if (m_graphql) {
        connect(m_graphql, &GraphqlController::responseReceived, this, [this](const QVariantMap& response) {
            const QString payload = responsePayload(response);
            QVariantMap metadata = m_pendingGraphqlMetadata;
            const QVariantMap responseMetadata = response.value("metadata").toMap();
            for (auto it = responseMetadata.cbegin(); it != responseMetadata.cend(); ++it) {
                metadata[it.key()] = it.value();
            }
            const QString status = responseStatus(response);
            const QString title = m_pendingGraphqlTitle.isEmpty() ? QStringLiteral("GraphQL query") : m_pendingGraphqlTitle;
            const QString graphqlError = metadata.value("graphqlErrors").toString();
            if (m_pendingGraphqlEventId >= 0) {
                updateEvent(m_pendingGraphqlEventId, "GraphQL", "exchange", title, status, payload,
                            responseHeaders(response), metadata,
                            graphqlError.isEmpty() ? httpErrorText(status) : graphqlError,
                            responseDuration(response), responseSize(response, payload));
            } else {
                addEvent("GraphQL", "exchange", title, status, payload,
                         responseHeaders(response), metadata,
                         graphqlError.isEmpty() ? httpErrorText(status) : graphqlError,
                         responseDuration(response), responseSize(response, payload));
            }
            m_pendingGraphqlEventId = -1;
            m_pendingGraphqlTitle.clear();
            m_pendingGraphqlHeaders.clear();
            m_pendingGraphqlPayload.clear();
            m_pendingGraphqlMetadata.clear();
        });
        connect(m_graphql, &GraphqlController::errorOccurred, this, [this](const QString& error) {
            const QString title = m_pendingGraphqlTitle.isEmpty() ? QStringLiteral("GraphQL request failed") : m_pendingGraphqlTitle;
            if (m_pendingGraphqlEventId >= 0) {
                updateEvent(m_pendingGraphqlEventId, "GraphQL", "error", title, "error", {},
                            m_pendingGraphqlHeaders, m_pendingGraphqlMetadata, error);
            } else {
                addEvent("GraphQL", "error", title, "error", {}, m_pendingGraphqlHeaders,
                         m_pendingGraphqlMetadata, error);
            }
            m_pendingGraphqlEventId = -1;
            m_pendingGraphqlTitle.clear();
            m_pendingGraphqlHeaders.clear();
            m_pendingGraphqlPayload.clear();
            m_pendingGraphqlMetadata.clear();
            emit errorOccurred(error);
        });
    }

    if (m_grpc) {
        connect(m_grpc, &GrpcController::responseReceived, this, [this](const QVariantMap& response) {
            const QString payload = responsePayload(response);
            addEvent("gRPC", "in", "Unary response", responseStatus(response), payload,
                     responseHeaders(response), {}, {}, responseDuration(response), responseSize(response, payload));
        });
        connect(m_grpc, &GrpcController::streamMessageReceived, this, [this](const QString& message) {
            addEvent("gRPC", "in", "Stream message", "received", message);
        });
        connect(m_grpc, &GrpcController::streamFinished, this, [this] {
            addEvent("gRPC", "in", "Stream finished", "finished");
        });
        connect(m_grpc, &GrpcController::errorOccurred, this, [this](const QString& error) {
            addEvent("gRPC", "error", "Call failed", "error", {}, {}, {}, error);
            emit errorOccurred(error);
        });
    }

    if (m_webSocket) {
        connect(m_webSocket, &WebSocketController::connected, this, [this] {
            addEvent("WebSocket", "in", "Connected", "open");
        });
        connect(m_webSocket, &WebSocketController::disconnected, this, [this] {
            addEvent("WebSocket", "in", "Disconnected", "closed");
        });
        connect(m_webSocket, &WebSocketController::messageReceived, this, [this](const QString& message) {
            addEvent("WebSocket", "in", "Received frame", "received", message);
        });
        connect(m_webSocket, &WebSocketController::errorOccurred, this, [this](const QString& error) {
            addEvent("WebSocket", "error", "Socket error", "error", {}, {}, {}, error);
            emit errorOccurred(error);
        });
    }

    if (m_zeroMq) {
        connect(m_zeroMq, &ZeroMqController::connected, this, [this] {
            addEvent("ZeroMQ", "in", "Connected", "ready");
        });
        connect(m_zeroMq, &ZeroMqController::disconnected, this, [this] {
            addEvent("ZeroMQ", "in", "Disconnected", "closed");
        });
        connect(m_zeroMq, &ZeroMqController::messageReceived, this, [this](const QString& message) {
            addEvent("ZeroMQ", "in", "Received frame", "received", message);
        });
        connect(m_zeroMq, &ZeroMqController::errorOccurred, this, [this](const QString& error) {
            addEvent("ZeroMQ", "error", "ZeroMQ error", "error", {}, {}, {}, error);
            emit errorOccurred(error);
        });
    }
}

void FlowController::addEvent(const QString& protocol, const QString& direction, const QString& title,
                              const QString& status, const QString& payload,
                              const QVariantList& headers, const QVariantMap& metadata,
                              const QString& error, int durationMs, int sizeBytes) {
    addEvent(m_nextExchangeId++, protocol, direction, title, status, payload, headers, metadata,
             error, durationMs, sizeBytes);
}

void FlowController::addEvent(int eventId, const QString& protocol, const QString& direction, const QString& title,
                              const QString& status, const QString& payload,
                              const QVariantList& headers, const QVariantMap& metadata,
                              const QString& error, int durationMs, int sizeBytes) {
    if (!m_captureEnabled) {
        return;
    }

    QVariantMap event;
    event["id"] = eventId;
    event["protocol"] = protocol;
    event["direction"] = direction;
    event["title"] = title;
    event["status"] = status;
    event["payload"] = payload;
    event["headers"] = headers;
    event["metadata"] = metadata;
    event["error"] = error;
    event["durationMs"] = durationMs;
    event["sizeBytes"] = sizeBytes >= 0 ? sizeBytes : payload.toUtf8().size();
    m_timelineModel.addEvent(event);
}

void FlowController::updateEvent(int eventId, const QString& protocol, const QString& direction, const QString& title,
                                 const QString& status, const QString& payload,
                                 const QVariantList& headers, const QVariantMap& metadata,
                                 const QString& error, int durationMs, int sizeBytes) {
    if (!m_captureEnabled) {
        return;
    }

    QVariantMap patch;
    patch["protocol"] = protocol;
    patch["direction"] = direction;
    patch["title"] = title;
    patch["status"] = status;
    patch["payload"] = payload;
    patch["headers"] = headers;
    patch["metadata"] = metadata;
    patch["error"] = error;
    patch["durationMs"] = durationMs;
    patch["sizeBytes"] = sizeBytes >= 0 ? sizeBytes : payload.toUtf8().size();
    if (!m_timelineModel.updateEvent(eventId, patch)) {
        addEvent(eventId, protocol, direction, title, status, payload, headers, metadata, error,
                 durationMs, sizeBytes);
    }
}

QVariantList FlowController::responseHeaders(const QVariantMap& response) {
    return response.value("headers").toList();
}

QString FlowController::responsePayload(const QVariantMap& response) {
    return response.value("body").toString();
}

int FlowController::responseDuration(const QVariantMap& response) {
    return static_cast<int>(response.value("time").toLongLong() / 1000);
}

int FlowController::responseSize(const QVariantMap& response, const QString& payload) {
    if (response.contains("size")) {
        return response.value("size").toInt();
    }
    return payload.toUtf8().size();
}

QString FlowController::responseStatus(const QVariantMap& response) {
    if (response.contains("statusCode")) {
        return QString::number(response.value("statusCode").toInt());
    }
    if (response.contains("status")) {
        return response.value("status").toString();
    }
    return "ok";
}

QString FlowController::httpErrorText(const QString& status) {
    bool ok = false;
    const int statusCode = status.toInt(&ok);
    if (!ok || statusCode < 400) {
        return {};
    }
    return QStringLiteral("HTTP %1").arg(statusCode);
}

bool FlowController::resolveForDispatch(const QString& source, QString* resolved, QStringList* missing) const {
    if (!m_contextStore) {
        if (resolved) {
            *resolved = source;
        }
        return true;
    }

    const ContextStore::ResolveResult result = m_contextStore->resolveValue(source);
    if (resolved) {
        *resolved = result.value;
    }
    if (missing) {
        missing->append(result.missing);
        missing->removeDuplicates();
    }
    return result.ok;
}

} // namespace flowdriver::ui

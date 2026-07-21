// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "models/exchange_timeline_model.hpp"

namespace flowdriver::ui {

ExchangeTimelineModel::ExchangeTimelineModel(QObject* parent)
    : QAbstractListModel(parent) {}

int ExchangeTimelineModel::rowCount(const QModelIndex& parent) const {
    if (parent.isValid()) {
        return 0;
    }
    return m_visibleRows.size();
}

QVariant ExchangeTimelineModel::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= m_visibleRows.size()) {
        return {};
    }

    const QVariantMap event = visibleEvent(index.row());
    switch (role) {
    case IdRole: return event.value("id");
    case ProtocolRole: return event.value("protocol");
    case DirectionRole: return event.value("direction");
    case TitleRole: return event.value("title");
    case StatusRole: return event.value("status");
    case TimestampRole: return event.value("timestamp");
    case DurationMsRole: return event.value("durationMs");
    case SizeBytesRole: return event.value("sizeBytes");
    case PayloadRole: return event.value("payload");
    case HeadersRole: return event.value("headers");
    case MetadataRole: return event.value("metadata");
    case ErrorRole: return event.value("error");
    default: return {};
    }
}

QHash<int, QByteArray> ExchangeTimelineModel::roleNames() const {
    return {
        {IdRole, "eventId"},
        {ProtocolRole, "protocol"},
        {DirectionRole, "direction"},
        {TitleRole, "title"},
        {StatusRole, "status"},
        {TimestampRole, "timestamp"},
        {DurationMsRole, "durationMs"},
        {SizeBytesRole, "sizeBytes"},
        {PayloadRole, "payload"},
        {HeadersRole, "headers"},
        {MetadataRole, "metadata"},
        {ErrorRole, "error"}
    };
}

int ExchangeTimelineModel::count() const {
    return m_visibleRows.size();
}

int ExchangeTimelineModel::selectedIndex() const {
    return m_selectedIndex;
}

void ExchangeTimelineModel::setSelectedIndex(int index) {
    const int bounded = (index >= 0 && index < m_visibleRows.size()) ? index : -1;
    if (m_selectedIndex == bounded) {
        return;
    }
    m_selectedIndex = bounded;
    emit selectedExchangeChanged();
}

QVariantMap ExchangeTimelineModel::selectedExchange() const {
    return get(m_selectedIndex);
}

QString ExchangeTimelineModel::filter() const {
    return m_filter;
}

void ExchangeTimelineModel::setFilter(const QString& filter) {
    const QString normalized = filter.isEmpty() ? QStringLiteral("All") : filter;
    if (m_filter == normalized) {
        return;
    }
    beginResetModel();
    m_filter = normalized;
    rebuildVisibleRows();
    m_selectedIndex = m_visibleRows.isEmpty() ? -1 : m_visibleRows.size() - 1;
    endResetModel();
    emit filterChanged();
    emit countChanged();
    emit selectedExchangeChanged();
}

int ExchangeTimelineModel::addEvent(const QVariantMap& event) {
    const QVariantMap normalized = normalizedEvent(event);
    const int sourceRow = m_events.size();
    m_events.append(normalized);

    if (!eventMatchesFilter(normalized)) {
        emit countChanged();
        return -1;
    }

    const int visibleRow = m_visibleRows.size();
    beginInsertRows(QModelIndex(), visibleRow, visibleRow);
    m_visibleRows.append(sourceRow);
    endInsertRows();
    emit countChanged();
    setSelectedIndex(visibleRow);
    return visibleRow;
}

bool ExchangeTimelineModel::updateEvent(int eventId, const QVariantMap& patch) {
    int sourceRow = -1;
    for (int i = 0; i < m_events.size(); ++i) {
        if (m_events.at(i).toMap().value("id").toInt() == eventId) {
            sourceRow = i;
            break;
        }
    }
    if (sourceRow < 0) {
        return false;
    }

    QVariantMap updated = m_events.at(sourceRow).toMap();
    for (auto it = patch.cbegin(); it != patch.cend(); ++it) {
        updated[it.key()] = it.value();
    }
    updated["id"] = eventId;
    updated = normalizedEvent(updated);

    beginResetModel();
    m_events[sourceRow] = updated;
    rebuildVisibleRows();
    m_selectedIndex = visibleIndexForEventId(eventId);
    endResetModel();

    emit countChanged();
    emit selectedExchangeChanged();
    return true;
}

QVariantList ExchangeTimelineModel::allEvents() const {
    return m_events;
}

void ExchangeTimelineModel::replaceEvents(const QVariantList& events) {
    beginResetModel();
    m_events.clear();
    m_visibleRows.clear();
    m_selectedIndex = -1;
    m_nextId = 1;
    for (const QVariant& item : events) {
        m_events.append(normalizedEvent(item.toMap()));
    }
    rebuildVisibleRows();
    if (!m_visibleRows.isEmpty()) {
        m_selectedIndex = m_visibleRows.size() - 1;
    }
    endResetModel();
    emit countChanged();
    emit selectedExchangeChanged();
}

void ExchangeTimelineModel::clear() {
    if (m_events.isEmpty()) {
        return;
    }
    beginResetModel();
    m_events.clear();
    m_visibleRows.clear();
    m_selectedIndex = -1;
    endResetModel();
    emit countChanged();
    emit selectedExchangeChanged();
}

QVariantMap ExchangeTimelineModel::get(int index) const {
    if (index < 0 || index >= m_visibleRows.size()) {
        return {};
    }
    return visibleEvent(index);
}

QVariantMap ExchangeTimelineModel::normalizedEvent(QVariantMap event) {
    QVariantMap normalized = event;
    if (!normalized.contains("id")) {
        normalized["id"] = m_nextId;
        ++m_nextId;
    } else {
        const int eventId = normalized.value("id").toInt();
        if (eventId >= m_nextId) {
            m_nextId = eventId + 1;
        }
    }
    if (!normalized.contains("timestamp")) {
        normalized["timestamp"] = QDateTime::currentDateTime().toString("HH:mm:ss.zzz");
    }
    if (!normalized.contains("durationMs")) normalized["durationMs"] = 0;
    if (!normalized.contains("sizeBytes")) normalized["sizeBytes"] = normalized.value("payload").toString().toUtf8().size();
    if (!normalized.contains("headers")) normalized["headers"] = QVariantList{};
    if (!normalized.contains("metadata")) normalized["metadata"] = QVariantMap{};
    if (!normalized.contains("error")) normalized["error"] = QString{};
    if (!normalized.contains("direction")) normalized["direction"] = QStringLiteral("in");
    if (!normalized.contains("protocol")) normalized["protocol"] = QStringLiteral("REST");
    return normalized;
}

void ExchangeTimelineModel::rebuildVisibleRows() {
    m_visibleRows.clear();
    for (int i = 0; i < m_events.size(); ++i) {
        const QVariantMap event = m_events.at(i).toMap();
        if (eventMatchesFilter(event)) {
            m_visibleRows.append(i);
        }
    }
}

bool ExchangeTimelineModel::eventMatchesFilter(const QVariantMap& event) const {
    const QString protocol = event.value("protocol").toString();
    const QString direction = event.value("direction").toString();
    const QString status = event.value("status").toString();
    bool statusCodeError = false;
    bool ok = false;
    const int statusCode = status.toInt(&ok);
    if (ok) {
        statusCodeError = statusCode >= 400;
    }
    const bool isError = direction == "error" || status == "error" || statusCodeError ||
                         !event.value("error").toString().isEmpty();

    if (m_filter == "All" || m_filter == "All Events") return true;
    if (m_filter == "Errors") return isError;
    if (m_filter == "HTTP" || m_filter == "REST") return protocol == "REST";
    if (m_filter == "RPC") return protocol == "gRPC";
    if (m_filter == "Streams") return protocol == "WebSocket";
    if (m_filter == "Queues") return protocol == "ZeroMQ";
    return protocol == m_filter;
}

QVariantMap ExchangeTimelineModel::visibleEvent(int index) const {
    const int sourceRow = m_visibleRows.at(index);
    return m_events.at(sourceRow).toMap();
}

int ExchangeTimelineModel::visibleIndexForEventId(int eventId) const {
    for (int i = 0; i < m_visibleRows.size(); ++i) {
        const QVariantMap event = m_events.at(m_visibleRows.at(i)).toMap();
        if (event.value("id").toInt() == eventId) {
            return i;
        }
    }
    return -1;
}

} // namespace flowdriver::ui

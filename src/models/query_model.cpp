// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "models/query_model.hpp"
#include <QUrl>
#include <QUrlQuery>

namespace flowdriver::ui {

QueryModel::QueryModel(QObject* parent)
    : QAbstractListModel(parent)
{
}

int QueryModel::rowCount(const QModelIndex& parent) const {
    if (parent.isValid()) return 0;

    return m_queries.size();
}

QVariant QueryModel::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() >= m_queries.size()) return QVariant();

    const auto& query = m_queries[index.row()];
    switch (role) {
        case KeyRole:
            return query.key;
        case ValueRole:
            return query.value;
        case EnabledRole:
            return query.enabled;
        default:
            return QVariant();
    }
}

bool QueryModel::setData(const QModelIndex& index, const QVariant& value, int role) {
    if (!index.isValid() || index.row() >= m_queries.size())
        return false;

    auto& query = m_queries[index.row()];

    switch (role) {
        case KeyRole:
            query.key = value.toString();
            break;
        case ValueRole:
            query.value = value.toString();
            break;
        case EnabledRole:
            query.enabled = value.toBool();
            break;
        default:
            return false;
    }

    emit dataChanged(index, index, {role});
    return true;
}

QHash<int, QByteArray> QueryModel::roleNames() const {
    QHash<int, QByteArray> roles;
    roles[KeyRole] = "key";
    roles[ValueRole] = "value";
    roles[EnabledRole] = "enabled";
    return roles;
}

void QueryModel::addQuery() {
    beginInsertRows(QModelIndex(), m_queries.size(), m_queries.size());
    m_queries.append({"", "", true});
    endInsertRows();
}

void QueryModel::removeQuery(int index) {
    if (index < 0 || index >= m_queries.size()) return;

    beginRemoveRows(QModelIndex(), index, index);
    m_queries.removeAt(index);
    endRemoveRows();
}

void QueryModel::setKey(int index, const QString& key) {
    if (index < 0 || index >= m_queries.size()) return;

    if (m_queries[index].key != key) {
        m_queries[index].key = key;
        QModelIndex modelIndex = createIndex(index, 0);
        emit dataChanged(modelIndex, modelIndex, {KeyRole});
    }
}

void QueryModel::setValue(int index, const QString& value) {
    if (index < 0 || index >= m_queries.size()) return;

    if (m_queries[index].value != value) {
        m_queries[index].value = value;
        QModelIndex modelIndex = createIndex(index, 0);
        emit dataChanged(modelIndex, modelIndex, {ValueRole});
    }
}

QString QueryModel::buildQueryString() const {
    QUrlQuery query;
    for (const auto& param : m_queries) {
        // Only include enabled parameters with non-empty keys
        if (param.enabled && !param.key.isEmpty()) {
            query.addQueryItem(param.key, param.value);
        }
    }
    return query.toString();
}

void QueryModel::clear() {
    beginResetModel();
    m_queries.clear();
    endResetModel();
}

} // namespace flowdriver::ui 

// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "stores/context_store.hpp"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QUuid>

namespace flowdriver::ui {

ContextStore::ContextStore(QObject* parent)
    : QAbstractListModel(parent) {
    reload();
}

int ContextStore::rowCount(const QModelIndex& parent) const {
    return parent.isValid() ? 0 : m_contexts.size();
}

QVariant ContextStore::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= m_contexts.size()) {
        return {};
    }
    const QVariantMap context = m_contexts.at(index.row()).toMap();
    switch (role) {
    case IdRole: return context.value("id");
    case NameRole: return context.value("name");
    case VariableCountRole: return context.value("variables").toList().size();
    case ActiveRole: return context.value("id").toString() == m_activeContextId;
    default: return {};
    }
}

QHash<int, QByteArray> ContextStore::roleNames() const {
    return {
        {IdRole, "contextId"},
        {NameRole, "name"},
        {VariableCountRole, "variableCount"},
        {ActiveRole, "active"}
    };
}

int ContextStore::count() const {
    return m_contexts.size();
}

QString ContextStore::activeContextId() const {
    return m_activeContextId;
}

void ContextStore::setActiveContextId(const QString& id) {
    if (m_activeContextId == id) {
        return;
    }
    if (!id.isEmpty() && contextIndex(id) < 0) {
        emit errorOccurred("Context does not exist");
        return;
    }
    m_activeContextId = id;
    save();
    emit activeContextChanged();
    emit dataChanged(index(0), index(qMax(0, m_contexts.size() - 1)));
}

QString ContextStore::activeContextName() const {
    const QString name = contextById(m_activeContextId).value("name").toString();
    return name.isEmpty() ? QStringLiteral("No Context") : name;
}

QVariantList ContextStore::activeVariables() const {
    return variablesForContext(m_activeContextId);
}

ContextStore::ResolveResult ContextStore::resolveValue(const QString& value) const {
    ResolveResult result;
    result.value = value;
    const QVariantMap variables = variableMap();
    QRegularExpression pattern(R"(\{\{([A-Za-z0-9_.-]+)\}\})");
    QRegularExpressionMatchIterator it = pattern.globalMatch(value);
    while (it.hasNext()) {
        const QRegularExpressionMatch match = it.next();
        const QString key = match.captured(1);
        if (!variables.contains(key)) {
            result.ok = false;
            result.missing.append(key);
            continue;
        }
        result.value.replace(match.captured(0), variables.value(key).toString());
    }
    result.missing.removeDuplicates();
    return result;
}

void ContextStore::reload() {
    QFile file(storagePath());
    QVariantList contexts;
    QString activeId;
    if (file.open(QIODevice::ReadOnly)) {
        const QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
        const QVariantMap root = doc.object().toVariantMap();
        contexts = root.value("contexts").toList();
        activeId = root.value("activeContextId").toString();
    }

    if (contexts.isEmpty()) {
        QVariantMap local;
        local["id"] = makeId();
        local["name"] = "Local";
        local["variables"] = QVariantList{};
        contexts.append(local);
        activeId = local.value("id").toString();
    }
    if (activeId.isEmpty()) {
        activeId = contexts.first().toMap().value("id").toString();
    }

    beginResetModel();
    m_contexts = contexts;
    m_activeContextId = activeId;
    endResetModel();
    emit countChanged();
    emit activeContextChanged();
    save();
}

QString ContextStore::createContext(const QString& name) {
    QVariantMap context;
    context["id"] = makeId();
    context["name"] = name.trimmed().isEmpty() ? QStringLiteral("New Context") : name.trimmed();
    context["variables"] = QVariantList{};

    beginInsertRows(QModelIndex(), m_contexts.size(), m_contexts.size());
    m_contexts.append(context);
    endInsertRows();
    m_activeContextId = context.value("id").toString();
    save();
    emit countChanged();
    emit activeContextChanged();
    return m_activeContextId;
}

bool ContextStore::deleteContext(const QString& id) {
    const int row = contextIndex(id);
    if (row < 0 || m_contexts.size() <= 1) {
        return false;
    }
    beginRemoveRows(QModelIndex(), row, row);
    m_contexts.removeAt(row);
    endRemoveRows();
    if (m_activeContextId == id) {
        m_activeContextId = m_contexts.first().toMap().value("id").toString();
    }
    save();
    emit countChanged();
    emit activeContextChanged();
    return true;
}

bool ContextStore::renameContext(const QString& id, const QString& name) {
    const int row = contextIndex(id);
    if (row < 0) {
        return false;
    }
    QVariantMap context = m_contexts.at(row).toMap();
    context["name"] = name.trimmed().isEmpty() ? QStringLiteral("Unnamed Context") : name.trimmed();
    m_contexts[row] = context;
    save();
    emit dataChanged(index(row), index(row));
    emit activeContextChanged();
    return true;
}

bool ContextStore::addVariable(const QString& contextId, const QString& key, const QString& value) {
    const int row = contextIndex(contextId);
    if (row < 0 || key.trimmed().isEmpty()) {
        return false;
    }
    QVariantMap context = m_contexts.at(row).toMap();
    QVariantList variables = context.value("variables").toList();
    QVariantMap variable;
    variable["key"] = key.trimmed();
    variable["value"] = value;
    variables.append(variable);
    context["variables"] = variables;
    m_contexts[row] = context;
    save();
    emit dataChanged(index(row), index(row));
    emit activeContextChanged();
    return true;
}

bool ContextStore::updateVariable(const QString& contextId, int variableIndex, const QString& key, const QString& value) {
    const int row = contextIndex(contextId);
    if (row < 0 || key.trimmed().isEmpty()) {
        return false;
    }
    QVariantMap context = m_contexts.at(row).toMap();
    QVariantList variables = context.value("variables").toList();
    if (variableIndex < 0 || variableIndex >= variables.size()) {
        return false;
    }
    QVariantMap variable;
    variable["key"] = key.trimmed();
    variable["value"] = value;
    variables[variableIndex] = variable;
    context["variables"] = variables;
    m_contexts[row] = context;
    save();
    emit dataChanged(index(row), index(row));
    emit activeContextChanged();
    return true;
}

bool ContextStore::removeVariable(const QString& contextId, int variableIndex) {
    const int row = contextIndex(contextId);
    if (row < 0) {
        return false;
    }
    QVariantMap context = m_contexts.at(row).toMap();
    QVariantList variables = context.value("variables").toList();
    if (variableIndex < 0 || variableIndex >= variables.size()) {
        return false;
    }
    variables.removeAt(variableIndex);
    context["variables"] = variables;
    m_contexts[row] = context;
    save();
    emit dataChanged(index(row), index(row));
    emit activeContextChanged();
    return true;
}

QVariantList ContextStore::variablesForContext(const QString& contextId) const {
    return contextById(contextId).value("variables").toList();
}

QString ContextStore::resolveForPreview(const QString& value) const {
    return resolveValue(value).value;
}

void ContextStore::setStoragePathForTests(const QString& path) {
    m_storagePathOverride = path;
    reload();
}

QString ContextStore::storagePath() const {
    if (!m_storagePathOverride.isEmpty()) {
        return m_storagePathOverride;
    }
    return QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/contexts.json";
}

bool ContextStore::save() const {
    QFileInfo info(storagePath());
    QDir dir(info.absolutePath());
    if (!dir.exists() && !dir.mkpath(".")) {
        return false;
    }
    QFile file(storagePath());
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        return false;
    }
    QVariantMap root;
    root["activeContextId"] = m_activeContextId;
    root["contexts"] = m_contexts;
    file.write(QJsonDocument::fromVariant(root).toJson(QJsonDocument::Indented));
    return true;
}

QVariantMap ContextStore::contextById(const QString& id) const {
    const int row = contextIndex(id);
    return row >= 0 ? m_contexts.at(row).toMap() : QVariantMap{};
}

int ContextStore::contextIndex(const QString& id) const {
    for (int i = 0; i < m_contexts.size(); ++i) {
        if (m_contexts.at(i).toMap().value("id").toString() == id) {
            return i;
        }
    }
    return -1;
}

QString ContextStore::makeId() const {
    return QUuid::createUuid().toString(QUuid::WithoutBraces);
}

QVariantMap ContextStore::variableMap() const {
    QVariantMap result;
    for (const QVariant& item : activeVariables()) {
        const QVariantMap variable = item.toMap();
        result[variable.value("key").toString()] = variable.value("value");
    }
    return result;
}

} // namespace flowdriver::ui

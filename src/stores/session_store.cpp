// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "stores/session_store.hpp"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QUuid>

namespace flowdriver::ui {

SessionStore::SessionStore(QObject* parent)
    : QAbstractListModel(parent) {
    reload();
}

int SessionStore::rowCount(const QModelIndex& parent) const {
    return parent.isValid() ? 0 : m_sessions.size();
}

QVariant SessionStore::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= m_sessions.size()) {
        return {};
    }
    const QVariantMap session = m_sessions.at(index.row()).toMap();
    switch (role) {
    case IdRole: return session.value("id");
    case NameRole: return session.value("name");
    case CreatedAtRole: return session.value("createdAt");
    case UpdatedAtRole: return session.value("updatedAt");
    case EventCountRole: return session.value("eventCount");
    default: return {};
    }
}

QHash<int, QByteArray> SessionStore::roleNames() const {
    return {
        {IdRole, "sessionId"},
        {NameRole, "name"},
        {CreatedAtRole, "createdAt"},
        {UpdatedAtRole, "updatedAt"},
        {EventCountRole, "eventCount"}
    };
}

int SessionStore::count() const {
    return m_sessions.size();
}

void SessionStore::reload() {
    QDir dir(sessionsDir());
    if (!dir.exists()) {
        dir.mkpath(".");
    }

    QVariantList loaded;
    const QFileInfoList files = dir.entryInfoList({"*.json"}, QDir::Files, QDir::Time);
    for (const QFileInfo& fileInfo : files) {
        QVariantMap session = readSessionFile(fileInfo.absoluteFilePath());
        if (session.isEmpty()) {
            continue;
        }
        const QVariantList events = session.value("events").toList();
        session["eventCount"] = events.size();
        loaded.append(session);
    }

    beginResetModel();
    m_sessions = loaded;
    endResetModel();
    emit countChanged();
}

QString SessionStore::saveSession(const QString& name, const QVariantList& events) {
    const QString now = QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs);
    QVariantMap session;
    session["id"] = makeId();
    session["name"] = name.trimmed().isEmpty() ? QStringLiteral("Untitled Session") : name.trimmed();
    session["createdAt"] = now;
    session["updatedAt"] = now;
    session["events"] = events;

    if (!writeSessionFile(session)) {
        return {};
    }
    reload();
    return session.value("id").toString();
}

QVariantMap SessionStore::loadSession(const QString& id) const {
    if (id.isEmpty()) {
        return {};
    }
    return readSessionFile(sessionPath(id));
}

bool SessionStore::renameSession(const QString& id, const QString& name) {
    QVariantMap session = loadSession(id);
    if (session.isEmpty()) {
        return false;
    }
    session["name"] = name.trimmed().isEmpty() ? QStringLiteral("Untitled Session") : name.trimmed();
    session["updatedAt"] = QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs);
    if (!writeSessionFile(session)) {
        return false;
    }
    reload();
    return true;
}

bool SessionStore::deleteSession(const QString& id) {
    if (id.isEmpty()) {
        return false;
    }
    QFile file(sessionPath(id));
    const bool removed = !file.exists() || file.remove();
    if (removed) {
        reload();
    }
    return removed;
}

void SessionStore::setStoragePathForTests(const QString& path) {
    m_storagePathOverride = path;
    reload();
}

QString SessionStore::sessionsDir() const {
    if (!m_storagePathOverride.isEmpty()) {
        return m_storagePathOverride;
    }
    return QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/sessions";
}

QString SessionStore::sessionPath(const QString& id) const {
    return sessionsDir() + "/" + id + ".json";
}

QVariantMap SessionStore::readSessionFile(const QString& path) const {
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly)) {
        return {};
    }
    const QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    if (!doc.isObject()) {
        return {};
    }
    return doc.object().toVariantMap();
}

bool SessionStore::writeSessionFile(const QVariantMap& session) const {
    QDir dir(sessionsDir());
    if (!dir.exists() && !dir.mkpath(".")) {
        return false;
    }

    QFile file(sessionPath(session.value("id").toString()));
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        return false;
    }
    const QJsonDocument doc = QJsonDocument::fromVariant(session);
    file.write(doc.toJson(QJsonDocument::Indented));
    return true;
}

QString SessionStore::makeId() const {
    return QUuid::createUuid().toString(QUuid::WithoutBraces);
}

} // namespace flowdriver::ui

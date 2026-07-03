// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "stores/proto_file_store.hpp"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QStandardPaths>

namespace flowdriver::ui {

ProtoFileStore::ProtoFileStore(QObject* parent)
    : QAbstractListModel(parent) {
    reload();
}

int ProtoFileStore::rowCount(const QModelIndex& parent) const {
    return parent.isValid() ? 0 : m_files.size();
}

QVariant ProtoFileStore::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= m_files.size()) {
        return {};
    }
    const QVariantMap file = m_files.at(index.row()).toMap();
    switch (role) {
    case PathRole: return file.value("path");
    case NameRole: return file.value("name");
    case LastLoadedAtRole: return file.value("lastLoadedAt");
    case ExistsRole: return QFileInfo::exists(file.value("path").toString());
    default: return {};
    }
}

QHash<int, QByteArray> ProtoFileStore::roleNames() const {
    return {
        {PathRole, "path"},
        {NameRole, "name"},
        {LastLoadedAtRole, "lastLoadedAt"},
        {ExistsRole, "exists"}
    };
}

int ProtoFileStore::count() const {
    return m_files.size();
}

void ProtoFileStore::reload() {
    QFile file(storagePath());
    QVariantList files;
    if (file.open(QIODevice::ReadOnly)) {
        files = QJsonDocument::fromJson(file.readAll()).array().toVariantList();
    }
    beginResetModel();
    m_files = files;
    endResetModel();
    emit countChanged();
}

bool ProtoFileStore::addProtoFile(const QString& path) {
    if (path.trimmed().isEmpty()) {
        return false;
    }
    const QString cleanPath = path.trimmed();
    const int existing = indexForPath(cleanPath);
    QVariantMap item;
    item["path"] = cleanPath;
    item["name"] = QFileInfo(cleanPath).fileName();
    item["lastLoadedAt"] = QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs);

    if (existing >= 0) {
        m_files[existing] = item;
        save();
        emit dataChanged(index(existing), index(existing));
        return true;
    }

    beginInsertRows(QModelIndex(), m_files.size(), m_files.size());
    m_files.append(item);
    endInsertRows();
    save();
    emit countChanged();
    return true;
}

bool ProtoFileStore::removeProtoFile(const QString& path) {
    const int row = indexForPath(path);
    if (row < 0) {
        return false;
    }
    beginRemoveRows(QModelIndex(), row, row);
    m_files.removeAt(row);
    endRemoveRows();
    save();
    emit countChanged();
    return true;
}

bool ProtoFileStore::touchProtoFile(const QString& path) {
    const int row = indexForPath(path);
    if (row < 0) {
        return addProtoFile(path);
    }
    QVariantMap item = m_files.at(row).toMap();
    item["lastLoadedAt"] = QDateTime::currentDateTimeUtc().toString(Qt::ISODateWithMs);
    m_files[row] = item;
    save();
    emit dataChanged(index(row), index(row));
    return true;
}

QVariantMap ProtoFileStore::get(int indexValue) const {
    if (indexValue < 0 || indexValue >= m_files.size()) {
        return {};
    }
    QVariantMap item = m_files.at(indexValue).toMap();
    item["exists"] = QFileInfo::exists(item.value("path").toString());
    return item;
}

void ProtoFileStore::setStoragePathForTests(const QString& path) {
    m_storagePathOverride = path;
    reload();
}

QString ProtoFileStore::storagePath() const {
    if (!m_storagePathOverride.isEmpty()) {
        return m_storagePathOverride;
    }
    return QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/proto-files.json";
}

bool ProtoFileStore::save() const {
    QFileInfo info(storagePath());
    QDir dir(info.absolutePath());
    if (!dir.exists() && !dir.mkpath(".")) {
        return false;
    }
    QFile file(storagePath());
    if (!file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
        return false;
    }
    file.write(QJsonDocument::fromVariant(m_files).toJson(QJsonDocument::Indented));
    return true;
}

int ProtoFileStore::indexForPath(const QString& path) const {
    for (int i = 0; i < m_files.size(); ++i) {
        if (m_files.at(i).toMap().value("path").toString() == path) {
            return i;
        }
    }
    return -1;
}

} // namespace flowdriver::ui

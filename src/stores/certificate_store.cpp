// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#include "stores/certificate_store.hpp"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QUuid>

namespace flowdriver::ui {

CertificateStore::CertificateStore(QObject* parent)
    : QAbstractListModel(parent) {
    reload();
}

int CertificateStore::rowCount(const QModelIndex& parent) const {
    return parent.isValid() ? 0 : m_profiles.size();
}

QVariant CertificateStore::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= m_profiles.size()) {
        return {};
    }
    const QVariantMap profile = m_profiles.at(index.row()).toMap();
    switch (role) {
    case IdRole: return profile.value("id");
    case NameRole: return profile.value("name");
    case RootCaPathRole: return profile.value("rootCaPath");
    case ClientCertPathRole: return profile.value("clientCertPath");
    case ClientKeyPathRole: return profile.value("clientKeyPath");
    case InsecureSkipVerifyRole: return profile.value("insecureSkipVerify");
    case TargetProtocolsRole: return profile.value("targetProtocols");
    case ActiveRole: return profile.value("id").toString() == m_activeProfileId;
    case ValidRole: return profileFilesValid(profile);
    default: return {};
    }
}

QHash<int, QByteArray> CertificateStore::roleNames() const {
    return {
        {IdRole, "profileId"},
        {NameRole, "name"},
        {RootCaPathRole, "rootCaPath"},
        {ClientCertPathRole, "clientCertPath"},
        {ClientKeyPathRole, "clientKeyPath"},
        {InsecureSkipVerifyRole, "insecureSkipVerify"},
        {TargetProtocolsRole, "targetProtocols"},
        {ActiveRole, "active"},
        {ValidRole, "valid"}
    };
}

int CertificateStore::count() const {
    return m_profiles.size();
}

QString CertificateStore::activeProfileId() const {
    return m_activeProfileId;
}

void CertificateStore::setActiveProfileId(const QString& id) {
    if (m_activeProfileId == id) {
        return;
    }
    if (!id.isEmpty() && profileIndex(id) < 0) {
        emit errorOccurred("Certificate profile does not exist");
        return;
    }
    m_activeProfileId = id;
    save();
    emit activeProfileChanged();
    if (!m_profiles.isEmpty()) {
        emit dataChanged(index(0), index(m_profiles.size() - 1));
    }
}

QString CertificateStore::activeProfileName() const {
    const QString name = activeProfile().value("name").toString();
    return name.isEmpty() ? QStringLiteral("No Certificate Profile") : name;
}

QVariantMap CertificateStore::activeProfile() const {
    return getProfile(m_activeProfileId);
}

void CertificateStore::reload() {
    QFile file(storagePath());
    QVariantMap root;
    if (file.open(QIODevice::ReadOnly)) {
        root = QJsonDocument::fromJson(file.readAll()).object().toVariantMap();
    }
    beginResetModel();
    m_profiles = root.value("profiles").toList();
    m_activeProfileId = root.value("activeProfileId").toString();
    endResetModel();
    emit countChanged();
    emit activeProfileChanged();
}

QString CertificateStore::saveProfile(const QString& id, const QString& name, const QString& rootCaPath,
                                      const QString& clientCertPath, const QString& clientKeyPath,
                                      bool insecureSkipVerify, const QStringList& targetProtocols) {
    QVariantMap profile;
    profile["id"] = id.trimmed().isEmpty() ? makeId() : id.trimmed();
    profile["name"] = name.trimmed().isEmpty() ? QStringLiteral("Certificate Profile") : name.trimmed();
    profile["rootCaPath"] = rootCaPath.trimmed();
    profile["clientCertPath"] = clientCertPath.trimmed();
    profile["clientKeyPath"] = clientKeyPath.trimmed();
    profile["insecureSkipVerify"] = insecureSkipVerify;
    profile["targetProtocols"] = targetProtocols;

    const int row = profileIndex(profile.value("id").toString());
    if (row >= 0) {
        m_profiles[row] = profile;
        save();
        emit dataChanged(index(row), index(row));
    } else {
        beginInsertRows(QModelIndex(), m_profiles.size(), m_profiles.size());
        m_profiles.append(profile);
        endInsertRows();
        save();
        emit countChanged();
    }
    if (m_activeProfileId.isEmpty()) {
        setActiveProfileId(profile.value("id").toString());
    }
    return profile.value("id").toString();
}

bool CertificateStore::deleteProfile(const QString& id) {
    const int row = profileIndex(id);
    if (row < 0) {
        return false;
    }
    beginRemoveRows(QModelIndex(), row, row);
    m_profiles.removeAt(row);
    endRemoveRows();
    if (m_activeProfileId == id) {
        m_activeProfileId.clear();
    }
    save();
    emit countChanged();
    emit activeProfileChanged();
    return true;
}

QVariantMap CertificateStore::getProfile(const QString& id) const {
    const int row = profileIndex(id);
    if (row < 0) {
        return {};
    }
    QVariantMap profile = m_profiles.at(row).toMap();
    profile["valid"] = profileFilesValid(profile);
    return profile;
}

QString CertificateStore::readPemFile(const QString& path) const {
    if (path.trimmed().isEmpty()) {
        return {};
    }
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return {};
    }
    return QString::fromUtf8(file.readAll());
}

void CertificateStore::setStoragePathForTests(const QString& path) {
    m_storagePathOverride = path;
    reload();
}

QString CertificateStore::storagePath() const {
    if (!m_storagePathOverride.isEmpty()) {
        return m_storagePathOverride;
    }
    return QStandardPaths::writableLocation(QStandardPaths::AppDataLocation) + "/certificates.json";
}

bool CertificateStore::save() const {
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
    root["activeProfileId"] = m_activeProfileId;
    root["profiles"] = m_profiles;
    file.write(QJsonDocument::fromVariant(root).toJson(QJsonDocument::Indented));
    return true;
}

int CertificateStore::profileIndex(const QString& id) const {
    for (int i = 0; i < m_profiles.size(); ++i) {
        if (m_profiles.at(i).toMap().value("id").toString() == id) {
            return i;
        }
    }
    return -1;
}

QString CertificateStore::makeId() const {
    return QUuid::createUuid().toString(QUuid::WithoutBraces);
}

bool CertificateStore::profileFilesValid(const QVariantMap& profile) const {
    const QStringList paths = {
        profile.value("rootCaPath").toString(),
        profile.value("clientCertPath").toString(),
        profile.value("clientKeyPath").toString()
    };
    for (const QString& path : paths) {
        if (!path.isEmpty() && !QFileInfo::exists(path)) {
            return false;
        }
    }
    return true;
}

} // namespace flowdriver::ui

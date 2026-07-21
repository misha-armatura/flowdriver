// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include <QAbstractListModel>
#include <QVariantList>
#include <QVariantMap>

namespace flowdriver::ui {

class CertificateStore : public QAbstractListModel {
    Q_OBJECT
    Q_PROPERTY(int count READ count NOTIFY countChanged)
    Q_PROPERTY(QString activeProfileId READ activeProfileId WRITE setActiveProfileId NOTIFY activeProfileChanged)
    Q_PROPERTY(QString activeProfileName READ activeProfileName NOTIFY activeProfileChanged)

public:
    enum Role {
        IdRole = Qt::UserRole + 1,
        NameRole,
        RootCaPathRole,
        ClientCertPathRole,
        ClientKeyPathRole,
        InsecureSkipVerifyRole,
        TargetProtocolsRole,
        ActiveRole,
        ValidRole
    };

    explicit CertificateStore(QObject* parent = nullptr);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;
    int count() const;

    QString activeProfileId() const;
    void setActiveProfileId(const QString& id);
    QString activeProfileName() const;
    QVariantMap activeProfile() const;

    Q_INVOKABLE void reload();
    Q_INVOKABLE QString saveProfile(const QString& id, const QString& name, const QString& rootCaPath,
                                    const QString& clientCertPath, const QString& clientKeyPath,
                                    bool insecureSkipVerify, const QStringList& targetProtocols);
    Q_INVOKABLE bool deleteProfile(const QString& id);
    Q_INVOKABLE QVariantMap getProfile(const QString& id) const;
    Q_INVOKABLE QString readPemFile(const QString& path) const;
    Q_INVOKABLE void setStoragePathForTests(const QString& path);

signals:
    void countChanged();
    void activeProfileChanged();
    void errorOccurred(const QString& error);

private:
    QString storagePath() const;
    bool save() const;
    int profileIndex(const QString& id) const;
    QString makeId() const;
    bool profileFilesValid(const QVariantMap& profile) const;

    QVariantList m_profiles;
    QString m_activeProfileId;
    QString m_storagePathOverride;
};

} // namespace flowdriver::ui

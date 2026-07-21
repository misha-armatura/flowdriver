// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include <QAbstractListModel>
#include <QVariantList>
#include <QVariantMap>

namespace flowdriver::ui {

class SessionStore : public QAbstractListModel {
    Q_OBJECT
    Q_PROPERTY(int count READ count NOTIFY countChanged)

public:
    enum Role {
        IdRole = Qt::UserRole + 1,
        NameRole,
        CreatedAtRole,
        UpdatedAtRole,
        EventCountRole
    };

    explicit SessionStore(QObject* parent = nullptr);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;
    int count() const;

    Q_INVOKABLE void reload();
    Q_INVOKABLE QString saveSession(const QString& name, const QVariantList& events);
    Q_INVOKABLE QVariantMap loadSession(const QString& id) const;
    Q_INVOKABLE bool renameSession(const QString& id, const QString& name);
    Q_INVOKABLE bool deleteSession(const QString& id);
    Q_INVOKABLE void setStoragePathForTests(const QString& path);

signals:
    void countChanged();
    void errorOccurred(const QString& error);

private:
    QString sessionsDir() const;
    QString sessionPath(const QString& id) const;
    QVariantMap readSessionFile(const QString& path) const;
    bool writeSessionFile(const QVariantMap& session) const;
    QString makeId() const;

    QVariantList m_sessions;
    QString m_storagePathOverride;
};

} // namespace flowdriver::ui

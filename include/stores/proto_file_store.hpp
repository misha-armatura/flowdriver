// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include <QAbstractListModel>
#include <QVariantList>

namespace flowdriver::ui {

class ProtoFileStore : public QAbstractListModel {
    Q_OBJECT
    Q_PROPERTY(int count READ count NOTIFY countChanged)

public:
    enum Role {
        PathRole = Qt::UserRole + 1,
        NameRole,
        LastLoadedAtRole,
        ExistsRole
    };

    explicit ProtoFileStore(QObject* parent = nullptr);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;
    int count() const;

    Q_INVOKABLE void reload();
    Q_INVOKABLE bool addProtoFile(const QString& path);
    Q_INVOKABLE bool removeProtoFile(const QString& path);
    Q_INVOKABLE bool touchProtoFile(const QString& path);
    Q_INVOKABLE QVariantMap get(int index) const;
    Q_INVOKABLE void setStoragePathForTests(const QString& path);

signals:
    void countChanged();
    void errorOccurred(const QString& error);

private:
    QString storagePath() const;
    bool save() const;
    int indexForPath(const QString& path) const;

    QVariantList m_files;
    QString m_storagePathOverride;
};

} // namespace flowdriver::ui

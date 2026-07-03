// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include <QAbstractListModel>
#include <QVariantList>
#include <QVariantMap>

namespace flowdriver::ui {

class ContextStore : public QAbstractListModel {
    Q_OBJECT
    Q_PROPERTY(int count READ count NOTIFY countChanged)
    Q_PROPERTY(QString activeContextId READ activeContextId WRITE setActiveContextId NOTIFY activeContextChanged)
    Q_PROPERTY(QString activeContextName READ activeContextName NOTIFY activeContextChanged)
    Q_PROPERTY(QVariantList activeVariables READ activeVariables NOTIFY activeContextChanged)

public:
    enum Role {
        IdRole = Qt::UserRole + 1,
        NameRole,
        VariableCountRole,
        ActiveRole
    };

    struct ResolveResult {
        bool ok{true};
        QString value;
        QStringList missing;
    };

    explicit ContextStore(QObject* parent = nullptr);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;
    int count() const;

    QString activeContextId() const;
    void setActiveContextId(const QString& id);
    QString activeContextName() const;
    QVariantList activeVariables() const;

    ResolveResult resolveValue(const QString& value) const;

    Q_INVOKABLE void reload();
    Q_INVOKABLE QString createContext(const QString& name);
    Q_INVOKABLE bool deleteContext(const QString& id);
    Q_INVOKABLE bool renameContext(const QString& id, const QString& name);
    Q_INVOKABLE bool addVariable(const QString& contextId, const QString& key, const QString& value);
    Q_INVOKABLE bool updateVariable(const QString& contextId, int index, const QString& key, const QString& value);
    Q_INVOKABLE bool removeVariable(const QString& contextId, int index);
    Q_INVOKABLE QVariantList variablesForContext(const QString& contextId) const;
    Q_INVOKABLE QString resolveForPreview(const QString& value) const;
    Q_INVOKABLE void setStoragePathForTests(const QString& path);

signals:
    void countChanged();
    void activeContextChanged();
    void errorOccurred(const QString& error);

private:
    QString storagePath() const;
    bool save() const;
    QVariantMap contextById(const QString& id) const;
    int contextIndex(const QString& id) const;
    QString makeId() const;
    QVariantMap variableMap() const;

    QVariantList m_contexts;
    QString m_activeContextId;
    QString m_storagePathOverride;
};

} // namespace flowdriver::ui

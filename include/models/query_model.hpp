// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include <QObject>
#include <QAbstractListModel>
#include <QList>
#include <QPair>

namespace flowdriver::ui {

class QueryModel : public QAbstractListModel {
    Q_OBJECT

public:
    enum Roles {
        KeyRole = Qt::UserRole + 1,
        ValueRole,
        EnabledRole
    };

    explicit QueryModel(QObject* parent = nullptr);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    bool setData(const QModelIndex& index, const QVariant& value, int role = Qt::EditRole) override;
    QHash<int, QByteArray> roleNames() const override;

    Q_INVOKABLE void addQuery();
    Q_INVOKABLE void removeQuery(int index);
    Q_INVOKABLE void setKey(int index, const QString& key);
    Q_INVOKABLE void setValue(int index, const QString& value);
    Q_INVOKABLE QString buildQueryString() const;

    Q_INVOKABLE void clear();

private:
    struct QueryParam {
        QString key;
        QString value;
        bool enabled = true;
    };

    QList<QueryParam> m_queries;
};

} // namespace flowdriver::ui 
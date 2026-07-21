// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

#pragma once

#include <QAbstractListModel>
#include <QDateTime>
#include <QVariantList>
#include <QVariantMap>

namespace flowdriver::ui {

class ExchangeTimelineModel : public QAbstractListModel {
    Q_OBJECT
    Q_PROPERTY(int count READ count NOTIFY countChanged)
    Q_PROPERTY(int selectedIndex READ selectedIndex WRITE setSelectedIndex NOTIFY selectedExchangeChanged)
    Q_PROPERTY(QVariantMap selectedExchange READ selectedExchange NOTIFY selectedExchangeChanged)
    Q_PROPERTY(QString filter READ filter WRITE setFilter NOTIFY filterChanged)

public:
    enum Role {
        IdRole = Qt::UserRole + 1,
        ProtocolRole,
        DirectionRole,
        TitleRole,
        StatusRole,
        TimestampRole,
        DurationMsRole,
        SizeBytesRole,
        PayloadRole,
        HeadersRole,
        MetadataRole,
        ErrorRole
    };

    explicit ExchangeTimelineModel(QObject* parent = nullptr);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    int count() const;
    int selectedIndex() const;
    void setSelectedIndex(int index);
    QVariantMap selectedExchange() const;
    QString filter() const;
    void setFilter(const QString& filter);

    Q_INVOKABLE int addEvent(const QVariantMap& event);
    Q_INVOKABLE bool updateEvent(int eventId, const QVariantMap& patch);
    Q_INVOKABLE QVariantList allEvents() const;
    Q_INVOKABLE void replaceEvents(const QVariantList& events);
    Q_INVOKABLE void clear();
    Q_INVOKABLE QVariantMap get(int index) const;

signals:
    void countChanged();
    void selectedExchangeChanged();
    void filterChanged();

private:
    QVariantMap normalizedEvent(QVariantMap event);
    void rebuildVisibleRows();
    bool eventMatchesFilter(const QVariantMap& event) const;
    QVariantMap visibleEvent(int index) const;
    int visibleIndexForEventId(int eventId) const;

    QVariantList m_events;
    QList<int> m_visibleRows;
    QString m_filter{"All"};
    int m_selectedIndex{-1};
    int m_nextId{1};
};

} // namespace flowdriver::ui

#pragma once

#include <QAbstractListModel>
#include <QString>
#include <QVector>
#include <memory>

namespace FlowDriver {

struct WorkspaceItem {
    QString name;
    QString path;
    QString lastModified;
    bool isCurrent{false};
};

class WorkspaceModel : public QAbstractListModel {
    Q_OBJECT

public:
    enum Roles {
        NameRole = Qt::UserRole + 1,
        PathRole,
        LastModifiedRole,
        IsCurrentRole
    };

    explicit WorkspaceModel(QObject* parent = nullptr);
    ~WorkspaceModel() override = default;

    // QAbstractListModel interface
    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    // Workspace management
    Q_INVOKABLE void createWorkspace(const QString& name, const QString& path);
    Q_INVOKABLE void openWorkspace(const QString& path);
    Q_INVOKABLE void closeWorkspace(const QString& path);
    Q_INVOKABLE void deleteWorkspace(const QString& path);
    Q_INVOKABLE QString getCurrentWorkspacePath() const;

signals:
    void workspaceChanged(const QString& path);
    void workspaceError(const QString& error);

private:
    QVector<WorkspaceItem> m_workspaces;
    void loadWorkspaces();
    void saveWorkspaces();
    QString m_settingsPath;
};

} // namespace FlowDriver 
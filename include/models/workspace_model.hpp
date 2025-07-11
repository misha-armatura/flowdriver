#pragma once

#include <QtCore>
#include <QtCore/QDateTime>
#include <QtCore/QString>
#include <QtCore/QUrl>
#include <vector>
#include <memory>
#include <nlohmann/json.hpp>

namespace flowdriver::ui {

/**
 * @brief Represents a single workspace item
 */
struct WorkspaceItem {
    QString name;
    QString path;
    QDateTime createdAt;
    QDateTime lastAccessed;
    QString description;
    
    // Serialization
    nlohmann::json toJson() const;
    static WorkspaceItem fromJson(const nlohmann::json& json);
};

/**
 * @brief Model for managing workspaces
 */
class WorkspaceModel : public QAbstractListModel {
    Q_OBJECT
    
    Q_PROPERTY(QString currentWorkspace READ currentWorkspace WRITE setCurrentWorkspace NOTIFY currentWorkspaceChanged)
    Q_PROPERTY(bool hasWorkspaces READ hasWorkspaces NOTIFY workspacesChanged)
    
public:
    enum Roles {
        NameRole = Qt::UserRole + 1,
        PathRole,
        CreatedAtRole,
        LastAccessedRole,
        DescriptionRole
    };
    
    explicit WorkspaceModel(QObject* parent = nullptr);
    
    // QAbstractListModel interface
    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;
    
    // Workspace management
    Q_INVOKABLE bool createWorkspace(const QString& name, const QString& path, const QString& description = QString());
    Q_INVOKABLE bool deleteWorkspace(const QString& path);
    Q_INVOKABLE bool renameWorkspace(const QString& oldPath, const QString& newName);
    Q_INVOKABLE bool updateWorkspaceDescription(const QString& path, const QString& description);
    Q_INVOKABLE QString workspacePath(const QString& name) const;
    Q_INVOKABLE bool exists(const QString& path) const;
    
    // Import/Export
    Q_INVOKABLE bool importWorkspace(const QUrl& source);
    Q_INVOKABLE bool exportWorkspace(const QString& path, const QUrl& destination);
    
    // Property accessors
    QString currentWorkspace() const { return m_currentWorkspace; }
    void setCurrentWorkspace(const QString& path);
    bool hasWorkspaces() const { return !m_workspaces.empty(); }
    
signals:
    void error(const QString& message);
    void workspaceCreated(const QString& path);
    void workspaceDeleted(const QString& path);
    void workspaceRenamed(const QString& oldPath, const QString& newPath);
    void workspacesChanged();
    void currentWorkspaceChanged();
    
private:
    bool loadWorkspaces();
    bool saveWorkspaces();
    QString workspaceConfigPath() const;
    QString ensureWorkspaceDirectory() const;
    
    static constexpr const char* kConfigFileName = "workspaces.json";
    
    std::vector<WorkspaceItem> m_workspaces;
    QString m_currentWorkspace;
};

} // namespace flowdriver::ui 
#include "models/workspace_model.hpp"
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QDebug>

namespace flowdriver::ui {

WorkspaceModel::WorkspaceModel(QObject* parent)
    : QAbstractListModel(parent) {
    loadWorkspaces();
}

int WorkspaceModel::rowCount(const QModelIndex& parent) const {
    if (parent.isValid()) return 0;
    return static_cast<int>(m_workspaces.size());
}

QVariant WorkspaceModel::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() >= static_cast<int>(m_workspaces.size()))
        return QVariant();

    const auto& workspace = m_workspaces[index.row()];
    
    switch (role) {
        case NameRole:
            return workspace.name;
        case PathRole:
            return workspace.path;
        case CreatedAtRole:
            return workspace.createdAt;
        case LastAccessedRole:
            return workspace.lastAccessed;
        case DescriptionRole:
            return workspace.description;
        default:
            return QVariant();
    }
}

QHash<int, QByteArray> WorkspaceModel::roleNames() const {
    QHash<int, QByteArray> roles;
    roles[NameRole] = "name";
    roles[PathRole] = "path";
    roles[CreatedAtRole] = "createdAt";
    roles[LastAccessedRole] = "lastAccessed";
    roles[DescriptionRole] = "description";
    return roles;
}

bool WorkspaceModel::createWorkspace(const QString& name, const QString& path, const QString& description) {
    if (exists(path)) {
        emit error(tr("Workspace already exists at path: %1").arg(path));
        return false;
    }
    
    QDir dir(path);
    if (!dir.exists() && !dir.mkpath(".")) {
        emit error(tr("Failed to create workspace directory: %1").arg(path));
        return false;
    }
    
    WorkspaceItem workspace;
    workspace.name = name;
    workspace.path = path;
    workspace.createdAt = QDateTime::currentDateTime();
    workspace.lastAccessed = workspace.createdAt;
    workspace.description = description;
    
    beginInsertRows(QModelIndex(), m_workspaces.size(), m_workspaces.size());
    m_workspaces.push_back(workspace);
    endInsertRows();
    
    if (saveWorkspaces()) {
        emit workspaceCreated(path);
        emit workspacesChanged();
        return true;
    }
    
    // Rollback on save failure
    beginRemoveRows(QModelIndex(), m_workspaces.size() - 1, m_workspaces.size() - 1);
    m_workspaces.pop_back();
    endRemoveRows();
    
    emit error(tr("Failed to save workspace configuration"));
    return false;
}

bool WorkspaceModel::deleteWorkspace(const QString& path) {
    auto it = std::find_if(m_workspaces.begin(), m_workspaces.end(),
                          [&path](const WorkspaceItem& w) { return w.path == path; });
    
    if (it == m_workspaces.end()) {
        emit error(tr("Workspace not found: %1").arg(path));
        return false;
    }
    
    int index = std::distance(m_workspaces.begin(), it);
    
    // If this is the current workspace, clear it
    if (path == m_currentWorkspace) {
        m_currentWorkspace.clear();
        emit currentWorkspaceChanged();
    }
    
    beginRemoveRows(QModelIndex(), index, index);
    m_workspaces.erase(it);
    endRemoveRows();
    
    if (saveWorkspaces()) {
        emit workspaceDeleted(path);
        emit workspacesChanged();
        return true;
    }
    
    emit error(tr("Failed to save workspace configuration after deletion"));
    return false;
}

bool WorkspaceModel::renameWorkspace(const QString& oldPath, const QString& newName) {
    auto it = std::find_if(m_workspaces.begin(), m_workspaces.end(),
                          [&oldPath](const WorkspaceItem& w) { return w.path == oldPath; });
    
    if (it == m_workspaces.end()) {
        emit error(tr("Workspace not found: %1").arg(oldPath));
        return false;
    }
    
    QString oldName = it->name;
    it->name = newName;
    it->lastAccessed = QDateTime::currentDateTime();
    
    if (saveWorkspaces()) {
        QModelIndex idx = index(std::distance(m_workspaces.begin(), it));
        emit dataChanged(idx, idx, {NameRole, LastAccessedRole});
        emit workspaceRenamed(oldPath, it->path);
        return true;
    }
    
    // Rollback on save failure
    it->name = oldName;
    emit error(tr("Failed to save workspace configuration after rename"));
    return false;
}

bool WorkspaceModel::updateWorkspaceDescription(const QString& path, const QString& description) {
    auto it = std::find_if(m_workspaces.begin(), m_workspaces.end(),
                          [&path](const WorkspaceItem& w) { return w.path == path; });
    
    if (it == m_workspaces.end()) {
        emit error(tr("Workspace not found: %1").arg(path));
        return false;
    }
    
    QString oldDescription = it->description;
    it->description = description;
    it->lastAccessed = QDateTime::currentDateTime();
    
    if (saveWorkspaces()) {
        QModelIndex idx = index(std::distance(m_workspaces.begin(), it));
        emit dataChanged(idx, idx, {DescriptionRole, LastAccessedRole});
        return true;
    }
    
    // Rollback on save failure
    it->description = oldDescription;
    emit error(tr("Failed to save workspace configuration after updating description"));
    return false;
}

QString WorkspaceModel::workspacePath(const QString& name) const {
    auto it = std::find_if(m_workspaces.begin(), m_workspaces.end(),
                          [&name](const WorkspaceItem& w) { return w.name == name; });
    return it != m_workspaces.end() ? it->path : QString();
}

bool WorkspaceModel::exists(const QString& path) const {
    return std::any_of(m_workspaces.begin(), m_workspaces.end(),
                      [&path](const WorkspaceItem& w) { return w.path == path; });
}

void WorkspaceModel::setCurrentWorkspace(const QString& path) {
    if (m_currentWorkspace == path)
        return;
        
    if (!path.isEmpty() && !exists(path)) {
        emit error(tr("Cannot set current workspace. Path not found: %1").arg(path));
        return;
    }
    
    m_currentWorkspace = path;
    
    if (!path.isEmpty()) {
        auto it = std::find_if(m_workspaces.begin(), m_workspaces.end(),
                              [&path](WorkspaceItem& w) { return w.path == path; });
        if (it != m_workspaces.end()) {
            it->lastAccessed = QDateTime::currentDateTime();
            QModelIndex idx = index(std::distance(m_workspaces.begin(), it));
            emit dataChanged(idx, idx, {LastAccessedRole});
            saveWorkspaces();
        }
    }
    
    emit currentWorkspaceChanged();
}

bool WorkspaceModel::importWorkspace(const QUrl& source) {
    if (!source.isLocalFile()) {
        emit error(tr("Can only import from local files"));
        return false;
    }
    
    QFile file(source.toLocalFile());
    if (!file.open(QIODevice::ReadOnly)) {
        emit error(tr("Failed to open import file: %1").arg(source.toLocalFile()));
        return false;
    }
    
    try {
        nlohmann::json j = nlohmann::json::parse(file.readAll().toStdString());
        WorkspaceItem workspace = WorkspaceItem::fromJson(j);
        
        // Ensure unique path
        if (exists(workspace.path)) {
            QString basePath = workspace.path;
            int counter = 1;
            do {
                workspace.path = QString("%1_%2").arg(basePath).arg(counter++);
            } while (exists(workspace.path));
        }
        
        beginInsertRows(QModelIndex(), m_workspaces.size(), m_workspaces.size());
        m_workspaces.push_back(workspace);
        endInsertRows();
        
        if (saveWorkspaces()) {
            emit workspaceCreated(workspace.path);
            emit workspacesChanged();
            return true;
        }
        
        // Rollback on save failure
        beginRemoveRows(QModelIndex(), m_workspaces.size() - 1, m_workspaces.size() - 1);
        m_workspaces.pop_back();
        endRemoveRows();
        
    } catch (const std::exception& e) {
        emit error(tr("Failed to parse import file: %1").arg(e.what()));
        return false;
    }
    
    emit error(tr("Failed to save workspace configuration after import"));
    return false;
}

bool WorkspaceModel::exportWorkspace(const QString& path, const QUrl& destination) {
    if (!destination.isLocalFile()) {
        emit error(tr("Can only export to local files"));
        return false;
    }
    
    auto it = std::find_if(m_workspaces.begin(), m_workspaces.end(),
                          [&path](const WorkspaceItem& w) { return w.path == path; });
    
    if (it == m_workspaces.end()) {
        emit error(tr("Workspace not found: %1").arg(path));
        return false;
    }
    
    QFile file(destination.toLocalFile());
    if (!file.open(QIODevice::WriteOnly)) {
        emit error(tr("Failed to open export file: %1").arg(destination.toLocalFile()));
        return false;
    }
    
    try {
        nlohmann::json j = it->toJson();
        file.write(QByteArray::fromStdString(j.dump(2)));
        return true;
    } catch (const std::exception& e) {
        emit error(tr("Failed to export workspace: %1").arg(e.what()));
        return false;
    }
}

bool WorkspaceModel::loadWorkspaces() {
    QString configPath = workspaceConfigPath();
    QFile file(configPath);
    
    if (!file.exists())
        return true; // No config file yet is not an error
        
    if (!file.open(QIODevice::ReadOnly)) {
        emit error(tr("Failed to open workspace configuration: %1").arg(configPath));
        return false;
    }
    
    try {
        nlohmann::json j = nlohmann::json::parse(file.readAll().toStdString());
        
        beginResetModel();
        m_workspaces.clear();
        
        for (const auto& workspaceJson : j["workspaces"]) {
            m_workspaces.push_back(WorkspaceItem::fromJson(workspaceJson));
        }
        
        // Get current workspace path, defaulting to empty string if not found
        auto currentWorkspace = j.value("currentWorkspace", "");
        m_currentWorkspace = QString::fromStdString(currentWorkspace);
        
        endResetModel();
        
        emit workspacesChanged();
        if (!m_currentWorkspace.isEmpty())
            emit currentWorkspaceChanged();
            
        return true;
    } catch (const std::exception& e) {
        emit error(tr("Failed to parse workspace configuration: %1").arg(e.what()));
        return false;
    }
}

bool WorkspaceModel::saveWorkspaces() {
    QString configPath = workspaceConfigPath();
    QFile file(configPath);
    
    if (!file.open(QIODevice::WriteOnly)) {
        emit error(tr("Failed to save workspace configuration: %1").arg(configPath));
        return false;
    }
    
    try {
        nlohmann::json j;
        j["workspaces"] = nlohmann::json::array();
        
        for (const auto& workspace : m_workspaces) {
            j["workspaces"].push_back(workspace.toJson());
        }
        
        j["currentWorkspace"] = m_currentWorkspace.toStdString();
        
        file.write(QByteArray::fromStdString(j.dump(2)));
        return true;
    } catch (const std::exception& e) {
        emit error(tr("Failed to save workspace configuration: %1").arg(e.what()));
        return false;
    }
}

QString WorkspaceModel::workspaceConfigPath() const {
    QString configDir = ensureWorkspaceDirectory();
    return QDir(configDir).filePath(kConfigFileName);
}

QString WorkspaceModel::ensureWorkspaceDirectory() const {
    QString configDir = QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation);
    QDir dir(configDir);
    
    if (!dir.exists() && !dir.mkpath(".")) {
        qWarning() << "Failed to create config directory:" << configDir;
    }
    
    return configDir;
}

nlohmann::json WorkspaceItem::toJson() const {
    nlohmann::json j;
    j["name"] = name.toStdString();
    j["path"] = path.toStdString();
    j["createdAt"] = createdAt.toString(Qt::ISODate).toStdString();
    j["lastAccessed"] = lastAccessed.toString(Qt::ISODate).toStdString();
    j["description"] = description.toStdString();
    return j;
}

WorkspaceItem WorkspaceItem::fromJson(const nlohmann::json& json) {
    WorkspaceItem item;
    item.name = QString::fromStdString(json["name"]);
    item.path = QString::fromStdString(json["path"]);
    item.createdAt = QDateTime::fromString(QString::fromStdString(json["createdAt"]), Qt::ISODate);
    item.lastAccessed = QDateTime::fromString(QString::fromStdString(json["lastAccessed"]), Qt::ISODate);
    
    // Handle optional description field
    if (json.contains("description")) {
        item.description = QString::fromStdString(json["description"]);
    }
    
    return item;
}

} // namespace flowdriver::ui 
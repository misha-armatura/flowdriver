#include "models/workspace_model.hpp"
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QStandardPaths>
#include <QDebug>

namespace FlowDriver {

WorkspaceModel::WorkspaceModel(QObject* parent)
    : QAbstractListModel(parent) {
    // Initialize settings path
    const QString configPath = QStandardPaths::writableLocation(QStandardPaths::AppConfigLocation);
    
    // Create config directory if it doesn't exist
    QDir configDir(configPath);
    if (!configDir.exists()) {
        qDebug() << "WorkspaceModel: Creating config directory:" << configPath;
        if (!configDir.mkpath(".")) {
            qWarning() << "WorkspaceModel: Failed to create config directory!";
        }
    }
    
    m_settingsPath = configPath + "/workspaces.json";
    
    qDebug() << "WorkspaceModel: Config path (absolute):" << QDir(configPath).absolutePath();
    qDebug() << "WorkspaceModel: Settings file (absolute):" << QDir(m_settingsPath).absolutePath();
    
    // Load existing workspaces
    loadWorkspaces();
}

int WorkspaceModel::rowCount(const QModelIndex& parent) const {
    if (parent.isValid())
        return 0;
    return m_workspaces.size();
}

QVariant WorkspaceModel::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() >= m_workspaces.size())
        return QVariant();

    const WorkspaceItem& item = m_workspaces[index.row()];
    
    switch (role) {
        case NameRole:
            return item.name;
        case PathRole:
            return item.path;
        case LastModifiedRole:
            return item.lastModified;
        case IsCurrentRole:
            return item.isCurrent;
        default:
            return QVariant();
    }
}

QHash<int, QByteArray> WorkspaceModel::roleNames() const {
    QHash<int, QByteArray> roles;
    roles[NameRole] = "name";
    roles[PathRole] = "path";
    roles[LastModifiedRole] = "lastModified";
    roles[IsCurrentRole] = "isCurrent";
    return roles;
}

void WorkspaceModel::createWorkspace(const QString& name, const QString& path) {
    qDebug() << "WorkspaceModel: Creating workspace:" << name << "at" << path;
    
    // Validate path
    QDir dir(path);
    if (!dir.exists()) {
        if (!dir.mkpath(".")) {
            QString error = QString("Failed to create workspace directory: %1").arg(dir.absolutePath());
            qDebug() << "WorkspaceModel:" << error;
            emit workspaceError(error);
            return;
        }
    }

    // Create workspace item
    WorkspaceItem item {
        name,
        path,
        QDateTime::currentDateTime().toString(Qt::ISODate),
        true
    };

    // Update current workspace
    for (auto& workspace : m_workspaces) {
        workspace.isCurrent = false;
    }

    // Add new workspace
    beginInsertRows(QModelIndex(), m_workspaces.size(), m_workspaces.size());
    m_workspaces.append(item);
    endInsertRows();

    saveWorkspaces();
    emit workspaceChanged(path);
    qDebug() << "WorkspaceModel: Workspace created successfully";
}

void WorkspaceModel::openWorkspace(const QString& path) {
    // Find and set current workspace
    for (int i = 0; i < m_workspaces.size(); ++i) {
        if (m_workspaces[i].path == path) {
            for (auto& workspace : m_workspaces) {
                workspace.isCurrent = false;
            }
            m_workspaces[i].isCurrent = true;
            m_workspaces[i].lastModified = QDateTime::currentDateTime().toString(Qt::ISODate);
            
            emit dataChanged(index(0, 0), index(m_workspaces.size() - 1, 0));
            saveWorkspaces();
            emit workspaceChanged(path);
            return;
        }
    }
    
    emit workspaceError("Workspace not found");
}

void WorkspaceModel::closeWorkspace(const QString& path) {
    for (int i = 0; i < m_workspaces.size(); ++i) {
        if (m_workspaces[i].path == path && m_workspaces[i].isCurrent) {
            m_workspaces[i].isCurrent = false;
            emit dataChanged(index(i, 0), index(i, 0));
            saveWorkspaces();
            emit workspaceChanged("");
            return;
        }
    }
}

void WorkspaceModel::deleteWorkspace(const QString& path) {
    for (int i = 0; i < m_workspaces.size(); ++i) {
        if (m_workspaces[i].path == path) {
            if (m_workspaces[i].isCurrent) {
                emit workspaceChanged("");
            }
            beginRemoveRows(QModelIndex(), i, i);
            m_workspaces.removeAt(i);
            endRemoveRows();
            saveWorkspaces();
            return;
        }
    }
}

QString WorkspaceModel::getCurrentWorkspacePath() const {
    for (const auto& workspace : m_workspaces) {
        if (workspace.isCurrent) {
            return workspace.path;
        }
    }
    return QString();
}

void WorkspaceModel::loadWorkspaces() {
    QFile file(m_settingsPath);
    if (!file.open(QIODevice::ReadOnly)) {
        qDebug() << "WorkspaceModel: Could not open workspaces file for reading:" << file.errorString();
        return;
    }

    QJsonDocument doc = QJsonDocument::fromJson(file.readAll());
    if (doc.isNull()) {
        qDebug() << "WorkspaceModel: Invalid JSON in workspaces file";
        return;
    }

    QJsonArray array = doc.array();
    qDebug() << "WorkspaceModel: Loading" << array.size() << "workspaces";

    beginResetModel();
    m_workspaces.clear();

    for (const QJsonValue& val : array) {
        QJsonObject obj = val.toObject();
        m_workspaces.append(WorkspaceItem{
            obj["name"].toString(),
            obj["path"].toString(),
            obj["lastModified"].toString(),
            obj["isCurrent"].toBool()
        });
        qDebug() << "WorkspaceModel: Loaded workspace:" << obj["name"].toString() << "at" << obj["path"].toString();
    }

    endResetModel();
}

void WorkspaceModel::saveWorkspaces() {
    QFile file(m_settingsPath);
    if (!file.open(QIODevice::WriteOnly)) {
        qDebug() << "WorkspaceModel: Could not open workspaces file for writing:" << file.errorString();
        emit workspaceError("Failed to save workspaces");
        return;
    }

    QJsonArray array;
    for (const auto& workspace : m_workspaces) {
        QJsonObject obj;
        obj["name"] = workspace.name;
        obj["path"] = workspace.path;
        obj["lastModified"] = workspace.lastModified;
        obj["isCurrent"] = workspace.isCurrent;
        array.append(obj);
    }

    QJsonDocument doc(array);
    if (file.write(doc.toJson()) == -1) {
        qDebug() << "WorkspaceModel: Failed to write workspaces file:" << file.errorString();
        emit workspaceError("Failed to save workspaces");
        return;
    }

    qDebug() << "WorkspaceModel: Saved" << m_workspaces.size() << "workspaces";
    file.close();
}

} // namespace FlowDriver 
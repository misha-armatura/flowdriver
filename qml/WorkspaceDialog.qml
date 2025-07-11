import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import FlowDriver.UI 1.0
import "./theme" as Theme
import "./components" as Components

Dialog {
    id: root
    
    // Properties
    property var theme: null
    property var workspaceModel: null
    
    // Signals
    signal workspaceSelected(string path)
    
    // Dialog setup
    title: qsTr("Workspace Manager")
    width: 600
    height: 400
    modal: true
    standardButtons: Dialog.Close
    
    // Custom header
    header: ColumnLayout {
        width: parent.width
        spacing: theme.spacing.sm
        
        // Title bar
        RowLayout {
            Layout.fillWidth: true
            Layout.margins: theme.spacing.sm
            
            Text {
                text: root.title
                font: theme.typography.titleLarge
                color: theme.colors.surfaceText
            }
            
            Item { Layout.fillWidth: true }
            
            Components.ModernButton {
                text: qsTr("New Workspace")
                icon.source: "icons/add.svg"
                onClicked: newWorkspaceDialog.open()
            }
            
            Components.ModernButton {
                text: qsTr("Import")
                onClicked: importDialog.open()
            }
        }
        
        // Search bar
        Components.ModernInput {
            id: searchInput
            Layout.fillWidth: true
            Layout.margins: theme.spacing.sm
            placeholderText: qsTr("Search workspaces...")
            leftIcon: "🔍"
        }
        
        // Separator
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: theme.colors.outlineVariant
        }
    }
    
    // Main content
    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        
        // Workspace list
        ListView {
            id: workspaceList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            
            model: root.workspaceModel
            
            delegate: ItemDelegate {
                width: workspaceList.width
                height: theme.spacing.listItemHeight * 1.5
                
                required property string name
                required property string path
                required property date createdAt
                required property date lastAccessed
                required property string description
                
                background: Rectangle {
                    color: parent.hovered ? theme.colors.surfaceVariant : "transparent"
                    
                    Rectangle {
                        width: 3
                        height: parent.height
                        color: theme.colors.primary
                        visible: root.workspaceModel.currentWorkspace === path
                    }
                }
                
                contentItem: ColumnLayout {
                    spacing: theme.spacing.xs
                    
                    RowLayout {
                        spacing: theme.spacing.sm
                        
                        Text {
                            text: "📁"
                            font.pixelSize: 16
                        }
                        
                        Text {
                            text: name
                            font: theme.typography.titleMedium
                            color: theme.colors.surfaceText
                        }
                        
                        Item { Layout.fillWidth: true }
                        
                        Text {
                            text: Qt.formatDateTime(lastAccessed, "yyyy-MM-dd hh:mm")
                            font: theme.typography.labelSmall
                            color: theme.colors.surfaceVariantText
                        }
                        
                        Components.ModernButton {
                            text: "⋮"
                            onClicked: workspaceMenu.popup()
                            
                            Menu {
                                id: workspaceMenu
                                
                                MenuItem {
                                    text: qsTr("Open")
                                    onTriggered: {
                                        root.workspaceModel.setCurrentWorkspace(path)
                                        root.workspaceSelected(path)
                                        root.close()
                                    }
                                }
                                
                                MenuItem {
                                    text: qsTr("Rename")
                                    onTriggered: renameDialog.open(name, path)
                                }
                                
                                MenuItem {
                                    text: qsTr("Export")
                                    onTriggered: exportDialog.open(path)
                                }
                                
                                MenuItem {
                                    text: qsTr("Delete")
                                    onTriggered: deleteDialog.open(name, path)
                                }
                            }
                        }
                    }
                    
                    Text {
                        Layout.fillWidth: true
                        text: description || qsTr("No description")
                        font: theme.typography.bodySmall
                        color: description ? theme.colors.surfaceVariantText : theme.colors.outline
                        elide: Text.ElideRight
                    }
                }
                
                onClicked: {
                    root.workspaceModel.setCurrentWorkspace(path)
                    root.workspaceSelected(path)
                    root.close()
                }
            }
            
            ScrollBar.vertical: ScrollBar {}
        }
    }
    
    // New Workspace Dialog
    Dialog {
        id: newWorkspaceDialog
        title: qsTr("Create New Workspace")
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        width: 400
        
        onAccepted: {
            if (nameInput.text.length > 0 && pathInput.text.length > 0) {
                root.workspaceModel.createWorkspace(
                    nameInput.text,
                    pathInput.text,
                    descriptionInput.text
                )
            }
        }
        
        onClosed: {
            nameInput.text = ""
            pathInput.text = ""
            descriptionInput.text = ""
        }
        
        ColumnLayout {
            width: parent.width
            spacing: theme.spacing.md
            
            Components.ModernInput {
                id: nameInput
                Layout.fillWidth: true
                placeholderText: qsTr("Workspace Name")
                leftIcon: "📝"
            }
            
            Components.ModernInput {
                id: pathInput
                Layout.fillWidth: true
                placeholderText: qsTr("Workspace Path")
                leftIcon: "📁"
                
                Components.ModernButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: qsTr("Browse")
                    onClicked: folderDialog.open()
                }
            }
            
            Components.ModernInput {
                id: descriptionInput
                Layout.fillWidth: true
                placeholderText: qsTr("Description (optional)")
                leftIcon: "📄"
            }
        }
    }
    
    // Rename Dialog
    Dialog {
        id: renameDialog
        title: qsTr("Rename Workspace")
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        width: 400
        
        property string workspacePath: ""
        
        function open(name, path) {
            renameInput.text = name
            workspacePath = path
            super.open()
        }
        
        onAccepted: {
            if (renameInput.text.length > 0) {
                root.workspaceModel.renameWorkspace(workspacePath, renameInput.text)
            }
        }
        
        ColumnLayout {
            width: parent.width
            spacing: theme.spacing.md
            
            Components.ModernInput {
                id: renameInput
                Layout.fillWidth: true
                placeholderText: qsTr("New Name")
                leftIcon: "📝"
            }
        }
    }
    
    // Delete Confirmation Dialog
    Dialog {
        id: deleteDialog
        title: qsTr("Delete Workspace")
        modal: true
        standardButtons: Dialog.Yes | Dialog.No
        
        property string workspaceName: ""
        property string workspacePath: ""
        
        function open(name, path) {
            workspaceName = name
            workspacePath = path
            super.open()
        }
        
        onAccepted: {
            root.workspaceModel.deleteWorkspace(workspacePath)
        }
        
        Text {
            text: qsTr("Are you sure you want to delete the workspace '%1'?\nThis action cannot be undone.").arg(deleteDialog.workspaceName)
            color: theme.colors.error
            wrapMode: Text.Wrap
            width: parent.width
        }
    }
    
    // Import Dialog
    FileDialog {
        id: importDialog
        title: qsTr("Import Workspace")
        nameFilters: ["Workspace files (*.json)"]
        fileMode: FileDialog.OpenFile
        
        onAccepted: {
            root.workspaceModel.importWorkspace(selectedFile)
        }
    }
    
    // Export Dialog
    FileDialog {
        id: exportDialog
        title: qsTr("Export Workspace")
        nameFilters: ["Workspace files (*.json)"]
        fileMode: FileDialog.SaveFile
        
        property string workspacePath: ""
        
        function open(path) {
            workspacePath = path
            super.open()
        }
        
        onAccepted: {
            root.workspaceModel.exportWorkspace(workspacePath, selectedFile)
        }
    }
    
    // Folder Selection Dialog
    FolderDialog {
        id: folderDialog
        title: qsTr("Select Workspace Location")
        
        onAccepted: {
            pathInput.text = selectedFolder
        }
    }
    
    // Error handling
    Connections {
        target: root.workspaceModel
        
        function onError(message) {
            errorDialog.text = message
            errorDialog.open()
        }
    }
    
    Dialog {
        id: errorDialog
        title: qsTr("Error")
        modal: true
        standardButtons: Dialog.Ok
        
        property alias text: errorText.text
        
        Text {
            id: errorText
            color: theme.colors.error
            wrapMode: Text.Wrap
            width: parent.width
        }
    }
} 
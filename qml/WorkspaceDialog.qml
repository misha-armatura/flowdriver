import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components" as Components
import "theme" as Theme

Dialog {
    id: workspaceDialog
    
    property var theme: parent.theme || null
    property var workspaceModel: null
    
    signal workspaceSelected(string path)
    
    title: "Workspace Manager"
    modal: true
    
    anchors.centerIn: parent
    width: 600
    height: 400
    
    background: Rectangle {
        color: theme ? theme.colors.surface : "#FFFFFF"
        radius: theme ? theme.spacing.radiusMd : 8
        border.width: 1
        border.color: theme ? theme.colors.outlineVariant : "#E0E0E0"
    }
    
    header: Rectangle {
        color: "transparent"
        height: theme ? theme.spacing.headerHeight : 56
        
        RowLayout {
            anchors.fill: parent
            anchors.margins: theme ? theme.spacing.md : 16
            spacing: theme ? theme.spacing.sm : 8
            
            Text {
                text: workspaceDialog.title
                font: theme ? theme.typography.titleLarge : Qt.font({ pixelSize: 22 })
                color: theme ? theme.colors.surfaceText : "#1C1B1F"
                Layout.fillWidth: true
            }
            
            Components.ModernButton {
                text: "New Workspace"
                theme: workspaceDialog.theme
                type: "primary"
                icon.source: "icons/add.svg"
                onClicked: {
                    if (workspaceModel) {
                        workspaceModel.createWorkspace()
                    }
                }
            }
        }
    }
    
    contentItem: Rectangle {
        color: "transparent"
        
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: theme ? theme.spacing.md : 16
            spacing: theme ? theme.spacing.md : 16
            
            ListView {
                id: workspaceList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                
                model: workspaceModel ? workspaceModel.workspaces : []
                
                delegate: ItemDelegate {
                    width: workspaceList.width
                    height: theme ? theme.spacing.listItemHeight : 48
                    
                    background: Rectangle {
                        color: "transparent"
                        radius: theme ? theme.spacing.radiusSm : 4
                        
                        Rectangle {
                            anchors.fill: parent
                            color: theme ? theme.colors.surfaceText : "#000000"
                            opacity: parent.parent.hovered ? 0.05 : 0
                            radius: parent.radius
                            
                            Behavior on opacity {
                                NumberAnimation { duration: theme ? theme.spacing.animationFast : 150 }
                            }
                        }
                    }
                    
                    contentItem: RowLayout {
                        spacing: theme ? theme.spacing.sm : 8
                        
                        Text {
                            text: "📁"
                            font.pixelSize: 16
                        }
                        
                        Text {
                            text: modelData
                            font: theme ? theme.typography.bodyMedium : Qt.font({ pixelSize: 14 })
                            color: theme ? theme.colors.surfaceText : "#1C1B1F"
                            Layout.fillWidth: true
                            elide: Text.ElideMiddle
                        }
                    }
                    
                    onClicked: {
                        workspaceDialog.workspaceSelected(modelData)
                        workspaceDialog.close()
                    }
                }
            }
        }
    }
    
    footer: DialogButtonBox {
        background: Rectangle {
            color: theme ? theme.colors.surfaceVariant : "#F4F4F4"
            
            Rectangle {
                width: parent.width
                height: 1
                color: theme ? theme.colors.outlineVariant : "#E0E0E0"
            }
        }
        
        Components.ModernButton {
            text: "Close"
            theme: workspaceDialog.theme
            DialogButtonBox.buttonRole: DialogButtonBox.RejectRole
        }
    }
} 
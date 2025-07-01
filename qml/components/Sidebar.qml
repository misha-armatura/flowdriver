import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme" as Theme
import ".." as App

Rectangle {
    id: sidebar
    
    // Get theme from parent
    property var theme: parent.theme || null
    property var workspaceModel: null
    
    // Public properties
    property bool collapsed: false
    property string currentProtocol: "REST"
    property alias model: protocolRepeater.model
    
    // Signals
    signal protocolSelected(string protocol)
    signal workspaceClicked()
    signal historyClicked()
    signal settingsClicked()
    
    // Sizing
    width: collapsed ? theme.spacing.sidebarWidthCollapsed : theme.spacing.sidebarWidth
    color: theme.colors.surface
    border.width: 1
    border.color: theme.colors.outlineVariant
    
    Behavior on width {
        NumberAnimation {
            duration: theme.spacing.animationMedium
            easing.type: Easing.OutCubic
        }
    }
    
    // Main content
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: theme.spacing.sm
        spacing: theme.spacing.md
        
        // Header section
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: theme.spacing.headerHeight - theme.spacing.md * 2
            
            RowLayout {
                anchors.fill: parent
                spacing: theme.spacing.sm
                
                // App icon/logo
                Rectangle {
                    Layout.preferredWidth: theme.spacing.iconLg
                    Layout.preferredHeight: theme.spacing.iconLg
                    radius: theme.spacing.radiusMd
                    color: theme.colors.primary
                    
                    Text {
                        anchors.centerIn: parent
                        text: "F"
                        font.family: theme.typography.titleLarge.family
                        font.pixelSize: theme.typography.titleLarge.pixelSize
                        font.weight: Font.Bold
                        color: theme.colors.primaryText
                    }
                }
                
                // App name
                Text {
                    Layout.fillWidth: true
                    text: "FlowDriver"
                    font: theme.typography.titleMedium
                    color: theme.colors.surfaceText
                    visible: !collapsed
                    
                    Behavior on opacity {
                        NumberAnimation { duration: theme.spacing.animationFast }
                    }
                }
                
                // Collapse button
                Button {
                    Layout.preferredWidth: theme.spacing.iconMd
                    Layout.preferredHeight: theme.spacing.iconMd
                    
                    background: Rectangle {
                        color: "transparent"
                        radius: theme.spacing.radiusSm
                        
                        Rectangle {
                            anchors.fill: parent
                            color: theme.colors.surfaceText
                            opacity: parent.parent.hovered ? 0.1 : 0
                            radius: parent.radius
                            
                            Behavior on opacity {
                                NumberAnimation { duration: theme.spacing.animationFast }
                            }
                        }
                    }
                    
                    contentItem: Text {
                        text: collapsed ? "→" : "←"
                        font.pixelSize: 14
                        color: theme.colors.surfaceText
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                    
                    onClicked: collapsed = !collapsed
                }
            }
        }
        
        // Separator
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: theme.colors.outlineVariant
        }
        
        // Protocol section
        Column {
            Layout.fillWidth: true
            spacing: theme.spacing.xs
            
            // Section header
            Text {
                text: "Protocols"
                font: theme.typography.labelMedium
                color: theme.colors.surfaceVariantText
                visible: !collapsed
                leftPadding: theme.spacing.sm
            }
            
            // Protocol items
            Repeater {
                id: protocolRepeater
                model: [
                    { name: "REST", icon: "🌐", color: theme.colors.restColor },
                    { name: "gRPC", icon: "⚡", color: theme.colors.grpcColor },
                    { name: "WebSocket", icon: "🔌", color: theme.colors.websocketColor },
                    { name: "ZeroMQ", icon: "📡", color: theme.colors.zeromqColor }
                ]
                
                delegate: Button {
                    width: parent.width
                    height: theme.spacing.listItemHeight
                    
                    property bool isSelected: modelData.name === currentProtocol
                    
                    background: Rectangle {
                        color: isSelected ? theme.colors.primaryContainer : "transparent"
                        radius: theme.spacing.radiusMd
                        
                        Rectangle {
                            anchors.fill: parent
                            color: theme.colors.surfaceText
                            opacity: parent.parent.hovered && !isSelected ? 0.05 : 0
                            radius: parent.radius
                            
                            Behavior on opacity {
                                NumberAnimation { duration: theme.spacing.animationFast }
                            }
                        }
                    }
                    
                    contentItem: RowLayout {
                        spacing: theme.spacing.sm
                        
                        // Protocol indicator
                        Rectangle {
                            Layout.preferredWidth: theme.spacing.iconSm
                            Layout.preferredHeight: theme.spacing.iconSm
                            radius: width / 2
                            color: modelData.color
                        }
                        
                        // Protocol icon
                        Text {
                            text: modelData.icon
                            font.pixelSize: 16
                            visible: collapsed
                        }
                        
                        // Protocol name
                        Text {
                            Layout.fillWidth: true
                            text: modelData.name
                            font: theme.typography.bodyMedium
                            color: isSelected ? theme.colors.primary : theme.colors.surfaceText
                            visible: !collapsed
                        }
                    }
                    
                    onClicked: {
                        currentProtocol = modelData.name
                        protocolSelected(modelData.name)
                    }
                }
            }
        }
        
        // Spacer
        Item {
            Layout.fillHeight: true
        }
        
        // Separator
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: theme.colors.outlineVariant
        }
        
        // Action buttons
        Column {
            Layout.fillWidth: true
            spacing: theme.spacing.xs
            
            // Workspace button
            Button {
                width: parent.width
                height: theme.spacing.listItemHeight
                
                background: Rectangle {
                    color: "transparent"
                    radius: theme.spacing.radiusMd
                    
                    Rectangle {
                        anchors.fill: parent
                        color: theme.colors.surfaceText
                        opacity: parent.parent.hovered ? 0.05 : 0
                        radius: parent.radius
                        
                        Behavior on opacity {
                            NumberAnimation { duration: theme.spacing.animationFast }
                        }
                    }
                }
                
                contentItem: RowLayout {
                    spacing: theme.spacing.sm
                    
                    Text {
                        text: "📁"
                        font.pixelSize: 16
                        Layout.alignment: Qt.AlignCenter
                    }
                    
                    Text {
                        Layout.fillWidth: true
                        text: "Workspace"
                        font: theme.typography.bodyMedium
                        color: theme.colors.surfaceText
                        visible: !collapsed
                    }
                }
                
                onClicked: {
                    workspaceDialog.open()
                    workspaceClicked()
                }
            }
            
            // History button
            Button {
                width: parent.width
                height: theme.spacing.listItemHeight
                
                background: Rectangle {
                    color: "transparent"
                    radius: theme.spacing.radiusMd
                    
                    Rectangle {
                        anchors.fill: parent
                        color: theme.colors.surfaceText
                        opacity: parent.parent.hovered ? 0.05 : 0
                        radius: parent.radius
                        
                        Behavior on opacity {
                            NumberAnimation { duration: theme.spacing.animationFast }
                        }
                    }
                }
                
                contentItem: RowLayout {
                    spacing: theme.spacing.sm
                    
                    Text {
                        text: "🕐"
                        font.pixelSize: 16
                        Layout.alignment: Qt.AlignCenter
                    }
                    
                    Text {
                        Layout.fillWidth: true
                        text: "History"
                        font: theme.typography.bodyMedium
                        color: theme.colors.surfaceText
                        visible: !collapsed
                    }
                }
                
                onClicked: historyClicked()
            }
            
            // Settings button
            Button {
                width: parent.width
                height: theme.spacing.listItemHeight
                
                background: Rectangle {
                    color: "transparent"
                    radius: theme.spacing.radiusMd
                    
                    Rectangle {
                        anchors.fill: parent
                        color: theme.colors.surfaceText
                        opacity: parent.parent.hovered ? 0.05 : 0
                        radius: parent.radius
                        
                        Behavior on opacity {
                            NumberAnimation { duration: theme.spacing.animationFast }
                        }
                    }
                }
                
                contentItem: RowLayout {
                    spacing: theme.spacing.sm
                    
                    Text {
                        text: "⚙️"
                        font.pixelSize: 16
                        Layout.alignment: Qt.AlignCenter
                    }
                    
                    Text {
                        Layout.fillWidth: true
                        text: "Settings"
                        font: theme.typography.bodyMedium
                        color: theme.colors.surfaceText
                        visible: !collapsed
                    }
                }
                
                onClicked: settingsClicked()
            }
        }
    }
    
    // Workspace dialog
    App.WorkspaceDialog {
        id: workspaceDialog
        theme: sidebar.theme
        workspaceModel: sidebar.workspaceModel
        onWorkspaceSelected: {
            // Handle workspace selection
            console.log("Selected workspace:", path)
        }
    }
} 

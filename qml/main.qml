import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import FlowDriver.UI 1.0
import "components" as Components
import Theme 1.0
import "views" as Views

ApplicationWindow {
    id: mainWindow
    visible: true
    width: 1200
    height: 800
    title: "FlowDriver"
    minimumWidth: 800
    minimumHeight: 600
    
    // Models
    WorkspaceModel {
        id: workspaceModel
    }
    
    // Main layout
    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        
        // Header bar
        Rectangle {
            Layout.fillWidth: true
            height: Theme.spacing.headerHeight
            color: Theme.colors.surfaceVariant
            border.width: 1
            border.color: Theme.colors.outlineVariant
            z: Theme.spacing.zIndexRaised
            
            RowLayout {
                anchors.fill: parent
                anchors.margins: Theme.spacing.sm
                spacing: Theme.spacing.sm
                
                // Protocol selector
                ComboBox {
                    id: protocolSelector
                    Layout.preferredWidth: 120
                    model: ["REST", "gRPC", "WebSocket", "ZeroMQ"]
                    currentIndex: model.indexOf(requestManager.currentProtocol)
                    
                    onCurrentTextChanged: {
                        if (currentText !== requestManager.currentProtocol) {
                            requestManager.setProtocol(currentText)
                        }
                    }
                }
                
                // Workspace selector
                ComboBox {
                    Layout.fillWidth: true
                    Layout.maximumWidth: 300
                    model: workspaceModel
                    textRole: "name"
                    valueRole: "path"
                    enabled: workspaceModel.hasWorkspaces
                    currentIndex: -1
                    
                    onCurrentValueChanged: {
                        if (currentValue) {
                            workspaceModel.currentWorkspace = currentValue
                        }
                    }
                    
                    // Workspace actions menu
                    MenuBar {
                        Menu {
                            id: workspaceMenu
                            
                            MenuItem {
                                text: qsTr("New Workspace")
                                onTriggered: workspaceDialog.newWorkspaceDialog.open()
                            }
                        }
                    }
                }
                
                // No workspace message
                Text {
                    visible: !workspaceModel.hasWorkspaces
                    text: qsTr("Create or select a workspace to get started")
                    font: Theme.typography.bodyMedium
                    color: Theme.colors.surfaceVariantText
                }
                
                Item { Layout.fillWidth: true }
                
                // Connection status indicator
                Rectangle {
                    Layout.preferredWidth: 12
                    Layout.preferredHeight: 12
                    radius: 6
                    color: requestManager.isConnected ? Theme.colors.success : Theme.colors.outline
                    visible: requestManager.currentProtocol !== "REST"
                    
                    SequentialAnimation on opacity {
                        running: requestManager.isConnected && requestManager.currentProtocol !== "REST"
                        loops: Animation.Infinite
                        NumberAnimation { from: 1; to: 0.3; duration: 1000 }
                        NumberAnimation { from: 0.3; to: 1; duration: 1000 }
                    }
                }
                
                Text {
                    text: requestManager.isConnected ? "Connected" : "Disconnected"
                    font: Theme.typography.labelMedium
                    color: requestManager.isConnected ? Theme.colors.success : Theme.colors.outline
                    visible: requestManager.currentProtocol !== "REST"
                }
            }
        }
        
        // Main content area with improved layout
        SplitView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            orientation: Qt.Vertical
            
            // Request builder section
            ModernCard {
                SplitView.fillWidth: true
                SplitView.preferredHeight: parent.height * 0.6
                SplitView.minimumHeight: 400
                elevation: Theme.spacing.elevationLow
                
                RequestBuilder {
                    id: requestBuilder
                    anchors.fill: parent
                    anchors.margins: 0 // Card already provides margins
                    requestManager: requestManager
                }
            }
            
            // Response section (only for REST)
            ModernCard {
                SplitView.fillWidth: true
                SplitView.fillHeight: true
                SplitView.minimumHeight: 200
                visible: requestManager.currentProtocol === "REST"
                elevation: Theme.spacing.elevationLow
                
                ResponseViewer {
                    id: responseViewer
                    anchors.fill: parent
                    anchors.margins: 0 // Card already provides margins
                    responseModel: responseModel
                    requestManager: requestManager
                }
            }
        }
    }
    
    // Loading overlay for the entire application
    LoadingOverlay {
        id: appLoadingOverlay
        anchors.fill: parent
        size: LoadingOverlay.Size.Medium
        // Will be controlled by various operations
    }
    
    // Error banner for application-wide error notifications
    ErrorBanner {
        id: appErrorBanner
        anchors {
            top: parent.top
            topMargin: Theme.spacing.headerHeight + Theme.spacing.sm
            left: parent.left
            right: parent.right
            margins: Theme.spacing.md
        }
        z: Theme.spacing.zIndexNotification
        autoHideDelay: 5000 // Auto-hide after 5 seconds
    }
    
    // Models for data binding
    RequestManager {
        id: requestManager
        authModel: authModel
        
        onResponseReceived: function(result) {
            responseModel.updateResponse(result)
        }
        
        onErrorOccurred: function(error) {
            appErrorBanner.showError(error)
            console.error("Request error:", error)
        }
        
        Component.onCompleted: {
            console.log("RequestManager initialized")
        }
    }
    
    BodyModel {
        id: bodyModel
    }
    
    HeadersModel {
        id: headersModel
    }
    
    AuthModel {
        id: authModel
    }
    
    ResponseModel {
        id: responseModel
    }
    
    QueryModel {
        id: queryModel
    }
    
    // Export dialog
    ExportDialog {
        id: exportDialog
        
        onExportSaved: function(filePath, format, responseData) {
            requestManager.saveResponseToFile(filePath, format, responseData)
        }
    }
    
    Connections {
        target: requestManager
        function onExportRequested(format, response) {
            exportDialog.openForFormat(format, response)
        }
    }
    
    // Status bar - Fixed positioning to not overlap content
    Rectangle {
        id: statusBar
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: Theme.spacing.footerHeight
        color: Theme.colors.surfaceVariant
        border.width: 1
        border.color: Theme.colors.outlineVariant
        z: Theme.spacing.zIndexRaised // Ensure it stays on top
        
        RowLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacing.sm
            
            Text {
                text: "Ready"
                font: Theme.typography.bodySmall
                color: Theme.colors.surfaceVariantText
            }
            
            Item { Layout.fillWidth: true }
            
            Text {
                text: `v1.0.0`
                font: Theme.typography.bodySmall
                color: Theme.colors.surfaceVariantText
            }
        }
    }
    
    // Add workspace dialog
    WorkspaceDialog {
        id: workspaceDialog
        theme: mainWindow.theme
        workspaceModel: mainWindow.workspaceModel
    }
} 

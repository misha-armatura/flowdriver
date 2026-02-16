// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import FlowDriver.UI 1.0
import "components" as Components
import "components"
import "theme"

ApplicationWindow {
    id: mainWindow
    visible: true
    width: 1200
    height: 800
    title: "FlowDriver"
    minimumWidth: 800
    minimumHeight: 600

    // Main layout
    ColumnLayout {
        anchors.fill: parent
        anchors.bottomMargin: Spacing.footerHeight
        spacing: 0
               
        // Main content area
        SplitView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            orientation: Qt.Vertical
            
            // Smooth transitions when protocol changes
            Behavior on opacity {
                NumberAnimation { duration: Spacing.animationMedium; easing.type: Easing.OutCubic }
            }
            
            // Request builder section
            Components.ModernCard {
                SplitView.fillWidth: true
                SplitView.preferredHeight: parent.height * 0.6
                SplitView.minimumHeight: 400
                SplitView.minimumWidth: 400
                elevation: Spacing.elevationLow
                
                RequestBuilder {
                    id: requestBuilder
                    anchors.fill: parent
                    anchors.margins: Spacing.sm
                    requestManager: requestManager
                }
            }
            
            // Response section (only for REST)
            Components.ModernCard {
                SplitView.fillWidth: true
                SplitView.fillHeight: true
                SplitView.minimumHeight: 200
                visible: requestManager.currentProtocol === "REST"
                elevation: Spacing.elevationLow
                
                ResponseViewer {
                    id: responseViewer
                    anchors.fill: parent
                    anchors.margins: 0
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
        isVisible: requestManager.isLoading
        message: {
            if (requestManager.isLoading) {
                switch(requestManager.currentProtocol) {
                    case "REST": return "📡 Sending REST request..."
                    case "WebSocket": return "🔌 Connecting to WebSocket..."
                    case "ZeroMQ": return "📡 Connecting to ZeroMQ..."
                    case "gRPC": return "⚡ Executing gRPC request..."
                    default: return "📤 Processing request..."
                }
            }
            return "Loading..."
        }
        blocking: requestManager.isLoading
    }
    
    // Error banner for application wide error notifications
    ErrorBanner {
        id: appErrorBanner
        anchors {
            top: parent.top
            topMargin: Spacing.sm
            left: parent.left
            right: parent.right
            margins: Spacing.md
        }
        z: Spacing.zIndexNotification
        autoHideDelay: 4000
    }
    
    // Models for data binding
    RequestManager {
        id: requestManager
        authModel: authModel

        onResponseReceived: function(result) {
            responseModel.updateResponse(result)
        }

        // Error handling moved to RequestBuilder.qml to avoid duplicate notifications
        onErrorOccurred: function(error) {
            console.error("Request error:", error)
        }

        Component.onCompleted: {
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
    
    // Status bar
    Rectangle {
        id: statusBar
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: Spacing.footerHeight
        color: Colors.surfaceVariant
        border.width: 1
        border.color: Colors.outlineVariant
        z: Spacing.zIndexRaised
        
        RowLayout {
            anchors.fill: parent
            anchors.margins: Spacing.sm
            
            Text {
                text: "Ready"
                font.pixelSize: 12
                color: Colors.surfaceVariantText
            }
            
            Item { Layout.fillWidth: true }
            
            Text {
                text: Qt.application.version && Qt.application.version.length > 0 ? `v${Qt.application.version}` : ""
                font.pixelSize: 12
                color: Colors.surfaceVariantText
            }
        }
    }
} 

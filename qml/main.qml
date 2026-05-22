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

    property var restControllerRef: restController
    property var grpcControllerRef: grpcController
    property var webSocketControllerRef: webSocketController
    property var zeroMqControllerRef: zeroMqController
    property var authModelRef: authModel

    ColumnLayout {
        anchors.fill: parent
        anchors.bottomMargin: Spacing.footerHeight
        spacing: 0
               
        SplitView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            orientation: Qt.Vertical
            
            Behavior on opacity {
                NumberAnimation { duration: Spacing.animationMedium; easing.type: Easing.OutCubic }
            }
            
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
                    appState: appState
                    restController: mainWindow.restControllerRef
                    grpcController: mainWindow.grpcControllerRef
                    webSocketController: mainWindow.webSocketControllerRef
                    zeroMqController: mainWindow.zeroMqControllerRef
                    authModel: mainWindow.authModelRef
                }
            }
            
            Components.ModernCard {
                SplitView.fillWidth: true
                SplitView.fillHeight: true
                SplitView.minimumHeight: 200
                visible: appState.currentProtocol === "REST"
                elevation: Spacing.elevationLow
                
                ResponseViewer {
                    id: responseViewer
                    anchors.fill: parent
                    anchors.margins: 0
                    responseModel: responseModel
                    restController: restController
                }
            }
        }
    }
    
    LoadingOverlay {
        id: appLoadingOverlay
        anchors.fill: parent
        size: LoadingOverlay.Size.Medium
        isVisible: (restController.isLoading || grpcController.isLoading || webSocketController.isLoading || zeroMqController.isLoading)
        message: {
            if ((restController.isLoading || grpcController.isLoading || webSocketController.isLoading || zeroMqController.isLoading)) {
                switch(appState.currentProtocol) {
                    case "REST": return "📡 Sending REST request..."
                    case "WebSocket": return "🔌 Connecting to WebSocket..."
                    case "ZeroMQ": return "📡 Connecting to ZeroMQ..."
                    case "gRPC": return "⚡ Executing gRPC request..."
                    default: return "📤 Processing request..."
                }
            }
            return "Loading..."
        }
        blocking: (restController.isLoading || grpcController.isLoading || webSocketController.isLoading || zeroMqController.isLoading)
    }
    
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
    
    QtObject {
        id: appState
        property string currentProtocol: "REST"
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
            restController.saveResponseToFile(filePath, format, responseData)
        }
    }
    
    Connections {
        target: restController
        function onResponseReceived(result) {
            responseModel.updateResponse(result)
        }
        function onExportRequested(format, response) {
            exportDialog.openForFormat(format, response)
        }
        function onErrorOccurred(error) {
            appErrorBanner.showError(error)
        }
    }

    Connections {
        target: grpcController
        function onResponseReceived(result) {
            responseModel.updateResponse(result)
        }
        function onStreamMessageReceived(message) {
            responseModel.updateResponse({ "statusCode": 200, "body": message, "headers": [] })
        }
        function onErrorOccurred(error) {
            appErrorBanner.showError(error)
        }
    }

    Connections {
        target: webSocketController
        function onErrorOccurred(error) {
            appErrorBanner.showError(error)
        }
    }

    Connections {
        target: zeroMqController
        function onResponseReceived(result) {
            responseModel.updateResponse(result)
        }
        function onErrorOccurred(error) {
            appErrorBanner.showError(error)
        }
    }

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

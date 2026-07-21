// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import FlowDriver.UI 1.0
import "components"
import "theme"

ApplicationWindow {
    id: mainWindow
    visible: true
    width: demoWorkspace ? 1600 : 1360
    height: demoWorkspace ? 960 : 860
    title: "FlowDriver"
    minimumWidth: 1080
    minimumHeight: 720

    property var restControllerRef: restController
    property var graphqlControllerRef: graphqlController
    property var grpcControllerRef: grpcController
    property var webSocketControllerRef: webSocketController
    property var zeroMqControllerRef: zeroMqController
    property var authModelRef: authModel
    property var flowControllerRef: flowController
    property var timelineModelRef: timelineModel
    property var sessionStoreRef: sessionStore
    property var contextStoreRef: contextStore
    property var protoFileStoreRef: protoFileStore
    property var certificateStoreRef: certificateStore
    property bool demoWorkspaceRef: demoWorkspace

    FlowCockpit {
        anchors.fill: parent
        flowController: mainWindow.flowControllerRef
        timelineModel: mainWindow.timelineModelRef
        restController: mainWindow.restControllerRef
        graphqlController: mainWindow.graphqlControllerRef
        grpcController: mainWindow.grpcControllerRef
        webSocketController: mainWindow.webSocketControllerRef
        zeroMqController: mainWindow.zeroMqControllerRef
        authModel: mainWindow.authModelRef
        sessionStore: mainWindow.sessionStoreRef
        contextStore: mainWindow.contextStoreRef
        protoFileStore: mainWindow.protoFileStoreRef
        certificateStore: mainWindow.certificateStoreRef
        demoWorkspace: mainWindow.demoWorkspaceRef
        errorBanner: appErrorBanner
    }

    ErrorBanner {
        id: appErrorBanner
        anchors {
            top: parent.top
            topMargin: 58
            left: parent.left
            right: parent.right
            margins: 18
        }
        z: Spacing.zIndexNotification
        autoHideDelay: 4000
    }

    Connections {
        target: flowController
        function onErrorOccurred(error) {
            appErrorBanner.showError(error)
        }
    }
}

// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"
import "theme"
import "resources"

Rectangle {
    id: root
    required property var flowController
    required property var timelineModel
    required property var restController
    required property var graphqlController
    required property var grpcController
    required property var webSocketController
    required property var zeroMqController
    required property var authModel
    required property var errorBanner
    required property var sessionStore
    required property var contextStore
    required property var protoFileStore
    required property var certificateStore
    property bool demoWorkspace: false

    property string selectedResource: ""

    color: Colors.background

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 52
            color: Colors.surface
            border.color: Colors.border
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                spacing: 14

                RowLayout {
                    spacing: 9
                    SvgIcon { name: "activity"; width: 20; height: 20; iconColor: Colors.accent }
                    Text { text: "FlowDriver"; font.pixelSize: 18; font.weight: Font.DemiBold; color: Colors.textPrimary }
                }

                Rectangle { Layout.preferredWidth: 1; Layout.fillHeight: true; Layout.topMargin: 14; Layout.bottomMargin: 14; color: Colors.border }
                Text { text: contextStore.activeContextName; font.pixelSize: 12; color: Colors.textSecondary }
                Rectangle {
                    Layout.preferredWidth: flowController.captureEnabled ? 78 : 82
                    Layout.preferredHeight: 26
                    radius: 13
                    color: flowController.captureEnabled ? Colors.successSoft : Colors.panelSoft
                    border.color: flowController.captureEnabled ? Colors.successBorder : Colors.border
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        Rectangle {
                            Layout.preferredWidth: 7
                            Layout.preferredHeight: 7
                            radius: 4
                            color: flowController.captureEnabled ? Colors.success : Colors.textMuted
                        }
                        Text {
                            text: flowController.captureEnabled ? "Capture" : "Paused"
                            font.pixelSize: 11
                            color: flowController.captureEnabled ? Colors.textPrimary : Colors.textSecondary
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: flowController.captureEnabled = !flowController.captureEnabled
                    }
                }
                Text { text: certificateStore.activeProfileId.length > 0 ? "Cert: " + certificateStore.activeProfileName : "Cert: none"; font.pixelSize: 12; color: Colors.textMuted }
                Item { Layout.fillWidth: true }
                Text { text: Qt.application.version && Qt.application.version.length > 0 ? "v" + Qt.application.version : ""; font.pixelSize: 12; color: Colors.textMuted }
            }
        }

        SplitView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            orientation: Qt.Horizontal

            FlowMap {
                SplitView.preferredWidth: 260
                SplitView.minimumWidth: 220
                flowController: root.flowController
                timelineModel: root.timelineModel
                sessionStore: root.sessionStore
                contextStore: root.contextStore
                protoFileStore: root.protoFileStore
                certificateStore: root.certificateStore
                selectedResource: root.selectedResource
                onResourceSelected: function(resource) {
                    root.selectedResource = root.selectedResource === resource ? "" : resource
                }
            }

            SplitView {
                SplitView.fillWidth: true
                SplitView.fillHeight: true
                orientation: Qt.Vertical

                ExchangeTimeline {
                    SplitView.fillWidth: true
                    SplitView.fillHeight: true
                    SplitView.minimumHeight: 260
                    flowController: root.flowController
                    timelineModel: root.timelineModel
                }

                Composer {
                    SplitView.fillWidth: true
                    SplitView.preferredHeight: 280
                    SplitView.minimumHeight: 220
                    flowController: root.flowController
                    restController: root.restController
                    graphqlController: root.graphqlController
                    grpcController: root.grpcController
                    webSocketController: root.webSocketController
                    zeroMqController: root.zeroMqController
                    authModel: root.authModel
                    errorBanner: root.errorBanner
                    demoWorkspace: root.demoWorkspace
                }
            }

            ExchangeInspector {
                SplitView.preferredWidth: 330
                SplitView.minimumWidth: 280
                visible: root.selectedResource === ""
                timelineModel: root.timelineModel
            }

            ResourcePanel {
                SplitView.preferredWidth: 390
                SplitView.minimumWidth: 340
                visible: root.selectedResource !== ""
                selectedResource: root.selectedResource
                flowController: root.flowController
                timelineModel: root.timelineModel
                sessionStore: root.sessionStore
                contextStore: root.contextStore
                protoFileStore: root.protoFileStore
                certificateStore: root.certificateStore
                grpcController: root.grpcController
                restController: root.restController
                webSocketController: root.webSocketController
                onCloseRequested: root.selectedResource = ""
            }
        }
    }
}

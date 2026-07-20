// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"
import "theme"

Rectangle {
    id: root
    required property var flowController
    required property var timelineModel
    required property var sessionStore
    required property var contextStore
    required property var protoFileStore
    required property var certificateStore
    property string selectedResource: ""

    signal resourceSelected(string resource)

    color: Colors.surface
    border.color: Colors.border
    border.width: 1

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Flow Map"
                font.pixelSize: 15
                font.weight: Font.DemiBold
                color: Colors.textPrimary
            }
            Item { Layout.fillWidth: true }
            Text {
                text: timelineModel.count + " shown"
                font.pixelSize: 11
                color: Colors.textMuted
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 62
            radius: 12
            color: Colors.panelSoft
            border.color: Colors.border

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 3
                Text {
                    text: "Active Flow"
                    font.pixelSize: 11
                    color: Colors.textMuted
                }
                Text {
                    text: "Local Debug Session"
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Colors.textPrimary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                text: "Flow Views"
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: Colors.textMuted
            }
            Repeater {
                model: [
                    {"label": "All traffic", "filter": "All", "icon": "activity"},
                    {"label": "REST", "filter": "REST", "icon": "send"},
                    {"label": "GraphQL", "filter": "GraphQL", "icon": "terminal"},
                    {"label": "gRPC", "filter": "gRPC", "icon": "terminal"},
                    {"label": "WebSocket", "filter": "WebSocket", "icon": "plug"},
                    {"label": "ZeroMQ", "filter": "ZeroMQ", "icon": "database"},
                    {"label": "Errors", "filter": "Errors", "icon": "shield"}
                ]
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    radius: 9
                    color: flowController.currentViewFilter === modelData.filter ? Colors.accentSoft : "transparent"
                    border.width: flowController.currentViewFilter === modelData.filter ? 1 : 0
                    border.color: Colors.accentBorder

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 9
                        SvgIcon {
                            name: modelData.icon
                            iconColor: flowController.currentViewFilter === modelData.filter ? Colors.accent : Colors.textMuted
                            width: 15
                            height: 15
                        }
                        Text {
                            text: modelData.label
                            font.pixelSize: 12
                            font.weight: flowController.currentViewFilter === modelData.filter ? Font.DemiBold : Font.Normal
                            color: flowController.currentViewFilter === modelData.filter ? Colors.textPrimary : Colors.textSecondary
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: flowController.currentViewFilter = modelData.filter
                    }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Colors.border }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8
            Text {
                text: "Resources"
                font.pixelSize: 11
                font.weight: Font.DemiBold
                color: Colors.textMuted
            }
            Repeater {
                model: [
                    {"label": "Sessions", "resource": "Sessions", "icon": "archive", "count": sessionStore.count},
                    {"label": "Contexts", "resource": "Contexts", "icon": "settings", "count": contextStore.count},
                    {"label": "Proto Files", "resource": "Proto Files", "icon": "file", "count": protoFileStore.count},
                    {"label": "Certificates", "resource": "Certificates", "icon": "shield", "count": certificateStore.count}
                ]
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    radius: 9
                    color: selectedResource === modelData.resource ? Colors.accentSoft : "transparent"
                    border.width: selectedResource === modelData.resource ? 1 : 0
                    border.color: Colors.accentBorder

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8
                        SvgIcon {
                            name: modelData.icon
                            iconColor: selectedResource === modelData.resource ? Colors.accent : Colors.textMuted
                            width: 15
                            height: 15
                        }
                        Text {
                            text: modelData.label
                            font.pixelSize: 12
                            color: selectedResource === modelData.resource ? Colors.textPrimary : Colors.textSecondary
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                        Text {
                            text: modelData.count
                            font.pixelSize: 11
                            color: Colors.textMuted
                        }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.resourceSelected(modelData.resource)
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        SimpleAppButton {
            Layout.fillWidth: true
            text: "Clear Timeline"
            variant: SimpleAppButton.Variant.Secondary
            enabled: timelineModel.count > 0
            onClicked: flowController.clearTimeline()
        }
    }
}

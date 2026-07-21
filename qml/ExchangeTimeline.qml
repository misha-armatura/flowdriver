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
    readonly property int scrollbarGutter: 14

    color: Colors.background

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Live Exchange"
                font.pixelSize: 18
                font.weight: Font.DemiBold
                color: Colors.textPrimary
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                Layout.preferredWidth: 104
                Layout.preferredHeight: 28
                radius: 14
                color: flowController.captureEnabled ? Colors.successSoft : Colors.surface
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
                        text: flowController.captureEnabled ? "Capture on" : "Capture off"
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
        }

        ListView {
            id: exchangeList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: timelineModel
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: FlowScrollBar {}

            onCountChanged: positionViewAtEnd()

            delegate: Rectangle {
                id: exchangeDelegate
                required property int index
                required property string protocol
                required property string direction
                required property string title
                required property string status
                required property string timestamp
                required property int durationMs
                required property int sizeBytes
                required property string error

                width: Math.max(0, exchangeList.width - root.scrollbarGutter)
                height: 62
                radius: 12
                color: timelineModel.selectedIndex === index ? Colors.accentSoft : Colors.surface
                border.width: 1
                border.color: timelineModel.selectedIndex === index ? Colors.accentBorder : Colors.border

                Rectangle {
                    width: 4
                    radius: 2
                    color: severityColor(status, direction, error)
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.topMargin: 10
                    anchors.bottomMargin: 10
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 12
                    spacing: 12

                    Text {
                        Layout.preferredWidth: 70
                        text: timestamp
                        font.pixelSize: 11
                        color: Colors.textMuted
                    }

                    ProtocolBadge { protocol: exchangeDelegate.protocol; compact: true }

                    Rectangle {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 22
                        radius: 11
                        color: directionColor(direction)
                        Text {
                            anchors.centerIn: parent
                            text: directionLabel(direction)
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: Colors.textPrimary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text {
                            Layout.fillWidth: true
                            text: title
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: Colors.textPrimary
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: error.length > 0 ? error : statusSummary(status, durationMs, sizeBytes)
                            font.pixelSize: 11
                            color: error.length > 0 ? Colors.error : Colors.textMuted
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        Layout.preferredWidth: 70
                        horizontalAlignment: Text.AlignRight
                        text: status
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: statusColor(status, error)
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: flowController.selectExchange(index)
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: Math.min(parent.width - 48, 420)
                height: 180
                radius: 18
                color: Colors.surface
                border.color: Colors.border
                visible: exchangeList.count === 0

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - 48
                    spacing: 12
                    SvgIcon {
                        Layout.alignment: Qt.AlignHCenter
                        name: "activity"
                        width: 32
                        height: 32
                        iconColor: Colors.textMuted
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "No exchanges captured"
                        horizontalAlignment: Text.AlignHCenter
                        font.pixelSize: 16
                        font.weight: Font.DemiBold
                        color: Colors.textPrimary
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Run REST, GraphQL, gRPC, socket, or ZeroMQ traffic to build the flow timeline."
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        font.pixelSize: 12
                        color: Colors.textMuted
                    }
                }
            }
        }
    }

    function directionLabel(direction) {
        if (direction === "out") return "out"
        if (direction === "in") return "in"
        if (direction === "exchange") return "req"
        return "err"
    }

    function directionColor(direction) {
        if (direction === "out") return Colors.infoSoft
        if (direction === "in") return Colors.successSoft
        if (direction === "exchange") return Colors.panelSoft
        return Colors.errorSoft
    }

    function severityColor(status, direction, error) {
        var code = parseInt(status)
        if (error.length > 0 || status === "error" || direction === "error" || (!isNaN(code) && code >= 400)) return Colors.error
        if (status === "open" || status === "ready" || status === "received" || status === "finished") return Colors.success
        if (status === "closed") return Colors.textMuted
        return Colors.info
    }

    function statusSummary(status, durationMs, sizeBytes) {
        var parts = []
        if (durationMs > 0) parts.push(durationMs + " ms")
        if (sizeBytes > 0) parts.push(formatBytes(sizeBytes))
        return parts.length > 0 ? parts.join(" · ") : "Captured event"
    }

    function statusColor(status, error) {
        if (error.length > 0 || status === "error") return Colors.error
        var code = parseInt(status)
        if (!isNaN(code)) return Colors.getStatusColor(code)
        if (status === "open" || status === "ready" || status === "received" || status === "finished") return Colors.success
        if (status === "pending" || status === "starting") return Colors.info
        return Colors.textSecondary
    }

    function formatBytes(bytes) {
        if (bytes < 1024) return bytes + " B"
        if (bytes < 1024 * 1024) return (bytes / 1024).toFixed(1) + " KB"
        return (bytes / (1024 * 1024)).toFixed(1) + " MB"
    }
}

// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"
import "theme"

Rectangle {
    id: root
    required property var timelineModel
    readonly property var exchange: timelineModel.selectedExchange
    readonly property bool hasExchange: exchange && exchange.id !== undefined
    readonly property int scrollbarGutter: 14

    color: Colors.surface
    border.color: Colors.border
    border.width: 1

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            Text { text: "Inspector"; font.pixelSize: 15; font.weight: Font.DemiBold; color: Colors.textPrimary }
            Item { Layout.fillWidth: true }
            ProtocolBadge { visible: hasExchange; protocol: hasExchange ? exchange.protocol : "REST"; compact: true }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: hasExchange ? 1 : 0

            Item {
                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - 32
                    spacing: 12
                    SvgIcon { Layout.alignment: Qt.AlignHCenter; name: "file"; width: 30; height: 30; iconColor: Colors.textMuted }
                    Text { Layout.fillWidth: true; text: "Select an exchange"; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 15; font.weight: Font.DemiBold; color: Colors.textPrimary }
                    Text { Layout.fillWidth: true; text: "Timeline events show payload, metadata, headers, timing, and errors here."; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: 12; color: Colors.textMuted }
                }
            }

            ScrollView {
                id: detailsScroll
                contentWidth: Math.max(0, availableWidth - root.scrollbarGutter)
                clip: true
                ScrollBar.vertical: FlowScrollBar {}
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ColumnLayout {
                    width: Math.max(0, detailsScroll.availableWidth - root.scrollbarGutter)
                    spacing: 12

                    Repeater {
                        model: [
                            {"label": "Title", "value": hasExchange ? exchange.title : ""},
                            {"label": "Direction", "value": hasExchange ? exchange.direction : ""},
                            {"label": "Status", "value": hasExchange ? exchange.status : ""},
                            {"label": "Time", "value": hasExchange ? exchange.timestamp : ""},
                            {"label": "Duration", "value": hasExchange && exchange.durationMs > 0 ? exchange.durationMs + " ms" : "-"},
                            {"label": "Size", "value": hasExchange && exchange.sizeBytes > 0 ? formatBytes(exchange.sizeBytes) : "-"}
                        ]
                        delegate: RowLayout {
                            required property var modelData
                            Layout.fillWidth: true
                            Text { Layout.preferredWidth: 78; text: modelData.label; font.pixelSize: 11; color: Colors.textMuted }
                            Text { Layout.fillWidth: true; text: modelData.value; font.pixelSize: 12; color: Colors.textPrimary; elide: Text.ElideRight }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Colors.border }

                    Text { Layout.fillWidth: true; text: "Payload"; font.pixelSize: 11; font.weight: Font.DemiBold; color: Colors.textMuted }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 110
                        radius: 10
                        color: Colors.panelSoft
                        border.color: Colors.border
                        ScrollView {
                            id: payloadScroll
                            anchors.fill: parent
                            anchors.margins: 10
                            clip: true
                            contentWidth: Math.max(0, availableWidth - root.scrollbarGutter)
                            ScrollBar.vertical: FlowScrollBar {}
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                            TextArea { width: Math.max(0, payloadScroll.availableWidth - root.scrollbarGutter); text: hasExchange && exchange.payload && exchange.payload.length > 0 ? exchange.payload : "No payload"; readOnly: true; selectByMouse: true; wrapMode: TextArea.Wrap; font.family: Typography.codeFont; font.pixelSize: 11; color: Colors.textPrimary; background: null }
                        }
                    }

                    Text { Layout.fillWidth: true; text: "Headers"; font.pixelSize: 11; font.weight: Font.DemiBold; color: Colors.textMuted }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Repeater {
                            model: hasExchange ? exchange.headers : []
                            delegate: RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                Text { Layout.preferredWidth: 90; text: modelData.name || modelData.key || "Header"; font.pixelSize: 11; color: Colors.textMuted; elide: Text.ElideRight }
                                Text { Layout.fillWidth: true; text: modelData.value || ""; font.pixelSize: 11; color: Colors.textPrimary; elide: Text.ElideRight }
                            }
                        }
                        Text { Layout.fillWidth: true; text: "No headers"; font.pixelSize: 11; color: Colors.textMuted; visible: !hasExchange || exchange.headers.length === 0 }
                    }

                    Text { Layout.fillWidth: true; text: "Metadata"; font.pixelSize: 11; font.weight: Font.DemiBold; color: Colors.textMuted }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 80
                        radius: 10
                        color: Colors.panelSoft
                        border.color: Colors.border
                        ScrollView {
                            id: metadataScroll
                            anchors.fill: parent
                            anchors.margins: 10
                            clip: true
                            contentWidth: Math.max(0, availableWidth - root.scrollbarGutter)
                            ScrollBar.vertical: FlowScrollBar {}
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                            TextArea { width: Math.max(0, metadataScroll.availableWidth - root.scrollbarGutter); text: metadataText(); readOnly: true; selectByMouse: true; wrapMode: TextArea.Wrap; font.family: Typography.codeFont; font.pixelSize: 11; color: Colors.textPrimary; background: null }
                        }
                    }

                    Text { Layout.fillWidth: true; text: "Error"; font.pixelSize: 11; font.weight: Font.DemiBold; color: Colors.textMuted }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 74
                        radius: 10
                        color: Colors.panelSoft
                        border.color: Colors.border
                        ScrollView {
                            id: errorScroll
                            anchors.fill: parent
                            anchors.margins: 10
                            clip: true
                            contentWidth: Math.max(0, availableWidth - root.scrollbarGutter)
                            ScrollBar.vertical: FlowScrollBar {}
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                            TextArea { width: Math.max(0, errorScroll.availableWidth - root.scrollbarGutter); text: hasExchange && exchange.error && exchange.error.length > 0 ? exchange.error : "No error"; readOnly: true; selectByMouse: true; wrapMode: TextArea.Wrap; font.family: Typography.codeFont; font.pixelSize: 11; color: Colors.textPrimary; background: null }
                        }
                    }
                }
            }
        }
    }


    function metadataText() {
        if (!hasExchange || !exchange.metadata) return "No metadata"
        var parts = []
        for (var key in exchange.metadata) parts.push(key + ": " + exchange.metadata[key])
        return parts.length > 0 ? parts.join("\n") : "No metadata"
    }

    function formatBytes(bytes) {
        if (bytes < 1024) return bytes + " B"
        if (bytes < 1024 * 1024) return (bytes / 1024).toFixed(1) + " KB"
        return (bytes / (1024 * 1024)).toFixed(1) + " MB"
    }
}

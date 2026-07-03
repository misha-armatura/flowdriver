// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../theme"

Item {
    id: root
    required property var sessionStore
    required property var flowController
    required property var timelineModel
    property string selectedSessionId: ""
    property string selectedSessionName: ""
    readonly property int scrollbarGutter: 14

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            SimpleAppTextField {
                id: sessionName
                Layout.fillWidth: true
                placeholderText: "Session name"
                text: "Local Debug Session"
            }
            SimpleAppButton {
                Layout.preferredWidth: 88
                text: "Save"
                enabled: timelineModel.count > 0
                onClicked: {
                    var id = sessionStore.saveSession(sessionName.text, flowController.timelineEvents())
                    if (id.length > 0) selectedSessionId = id
                }
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: sessionStore
            ScrollBar.vertical: FlowScrollBar {}
            delegate: Rectangle {
                required property string sessionId
                required property string name
                required property string updatedAt
                required property int eventCount
                width: Math.max(0, ListView.view.width - root.scrollbarGutter)
                height: 64
                radius: 10
                color: root.selectedSessionId === sessionId ? Colors.accentSoft : Colors.panelSoft
                border.color: root.selectedSessionId === sessionId ? Colors.accentBorder : Colors.border

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 3
                    Text { Layout.fillWidth: true; text: name; font.pixelSize: 13; font.weight: Font.DemiBold; color: Colors.textPrimary; elide: Text.ElideRight }
                    Text { Layout.fillWidth: true; text: eventCount + " events · " + updatedAt; font.pixelSize: 11; color: Colors.textMuted; elide: Text.ElideRight }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selectedSessionId = sessionId
                        root.selectedSessionName = name
                    }
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: parent.width - 24
                height: 120
                radius: 14
                color: Colors.panelSoft
                border.color: Colors.border
                visible: sessionStore.count === 0
                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - 32
                    spacing: 8
                    Text { Layout.fillWidth: true; text: "No saved sessions"; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 14; font.weight: Font.DemiBold; color: Colors.textPrimary }
                    Text { Layout.fillWidth: true; text: "Run traffic and save the current timeline."; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: 12; color: Colors.textMuted }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            SimpleAppButton {
                Layout.fillWidth: true
                text: "Load"
                enabled: selectedSessionId.length > 0
                onClicked: {
                    var session = sessionStore.loadSession(selectedSessionId)
                    flowController.restoreTimeline(session.events || [])
                }
            }
            SimpleAppButton {
                Layout.fillWidth: true
                text: "Remove"
                variant: SimpleAppButton.Variant.Destructive
                enabled: selectedSessionId.length > 0
                onClicked: {
                    sessionStore.deleteSession(selectedSessionId)
                    selectedSessionId = ""
                }
            }
        }
    }
}

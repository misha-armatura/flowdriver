// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../theme"

Item {
    id: root
    required property var contextStore
    property string selectedContextId: contextStore.activeContextId
    property int refreshKey: 0
    readonly property int scrollbarGutter: 14

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            SimpleAppButton {
                Layout.fillWidth: true
                text: "New Context"
                variant: SimpleAppButton.Variant.Secondary
                onClicked: {
                    root.selectedContextId = contextStore.createContext("New Context")
                    root.refreshKey++
                }
            }
            SimpleAppButton {
                Layout.fillWidth: true
                text: "Set Active"
                enabled: root.selectedContextId.length > 0
                onClicked: contextStore.activeContextId = root.selectedContextId
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: 130
            clip: true
            spacing: 6
            model: contextStore
            ScrollBar.vertical: FlowScrollBar {}
            delegate: Rectangle {
                required property string contextId
                required property string name
                required property int variableCount
                required property bool active
                width: Math.max(0, ListView.view.width - root.scrollbarGutter)
                height: 38
                radius: 9
                color: root.selectedContextId === contextId ? Colors.accentSoft : Colors.panelSoft
                border.color: active ? Colors.successBorder : Colors.border
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    Text { text: name; Layout.fillWidth: true; font.pixelSize: 12; color: Colors.textPrimary; elide: Text.ElideRight }
                    Text { text: variableCount; font.pixelSize: 11; color: Colors.textMuted }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selectedContextId = contextId }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            SimpleAppTextField {
                id: renameField
                Layout.fillWidth: true
                placeholderText: "Context name"
            }
            SimpleAppButton {
                Layout.preferredWidth: 86
                text: "Rename"
                enabled: root.selectedContextId.length > 0 && renameField.text.length > 0
                onClicked: contextStore.renameContext(root.selectedContextId, renameField.text)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            SimpleAppTextField { id: keyField; Layout.fillWidth: true; placeholderText: "baseUrl" }
            SimpleAppTextField { id: valueField; Layout.fillWidth: true; placeholderText: "https://api.example.com" }
            SimpleAppButton {
                Layout.preferredWidth: 70
                text: "Add"
                enabled: root.selectedContextId.length > 0 && keyField.text.length > 0
                onClicked: {
                    contextStore.addVariable(root.selectedContextId, keyField.text, valueField.text)
                    keyField.text = ""
                    valueField.text = ""
                    root.refreshKey++
                }
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 6
            model: {
                root.refreshKey
                return contextStore.variablesForContext(root.selectedContextId)
            }
            ScrollBar.vertical: FlowScrollBar {}
            delegate: RowLayout {
                required property int index
                required property var modelData
                width: Math.max(0, ListView.view.width - root.scrollbarGutter)
                spacing: 6
                SimpleAppTextField { id: keyEdit; Layout.preferredWidth: 120; text: modelData.key || ""; onEditingFinished: { contextStore.updateVariable(root.selectedContextId, index, text, valueEdit.text); root.refreshKey++ } }
                SimpleAppTextField { id: valueEdit; Layout.fillWidth: true; text: modelData.value || ""; onEditingFinished: { contextStore.updateVariable(root.selectedContextId, index, keyEdit.text, text); root.refreshKey++ } }
                SimpleAppButton { Layout.preferredWidth: 82; text: "Remove"; variant: SimpleAppButton.Variant.Secondary; onClicked: { contextStore.removeVariable(root.selectedContextId, index); root.refreshKey++ } }
            }
            Text { anchors.centerIn: parent; text: "No variables in selected context"; color: Colors.textMuted; visible: parent.count === 0 }
        }
    }
}

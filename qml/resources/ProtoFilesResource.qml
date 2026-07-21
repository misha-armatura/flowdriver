// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import "../components"
import "../theme"

Item {
    id: root
    required property var protoFileStore
    required property var grpcController
    property string selectedPath: ""
    readonly property int scrollbarGutter: 14

    FileDialog {
        id: protoDialog
        title: "Add Proto File"
        nameFilters: ["Proto files (*.proto)"]
        onAccepted: {
            var path = selectedFile.toString()
            if (Qt.platform.os === "windows") path = path.replace(/^(file:\/{3})/, "")
            else path = path.replace(/^(file:\/{2})/, "")
            protoFileStore.addProtoFile(path)
            selectedPath = path
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            SimpleAppButton { Layout.fillWidth: true; text: "Add Proto"; onClicked: protoDialog.open() }
            SimpleAppButton {
                Layout.fillWidth: true
                text: "Load"
                enabled: selectedPath.length > 0
                onClicked: {
                    protoFileStore.touchProtoFile(selectedPath)
                    grpcController.loadProtoFile(selectedPath)
                }
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 8
            model: protoFileStore
            ScrollBar.vertical: FlowScrollBar {}
            delegate: Rectangle {
                required property string path
                required property string name
                required property string lastLoadedAt
                required property bool exists
                width: Math.max(0, ListView.view.width - root.scrollbarGutter)
                height: 68
                radius: 10
                color: root.selectedPath === path ? Colors.accentSoft : Colors.panelSoft
                border.color: root.selectedPath === path ? Colors.accentBorder : (exists ? Colors.border : Colors.errorSoft)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10
                    spacing: 3
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: name; Layout.fillWidth: true; font.pixelSize: 13; font.weight: Font.DemiBold; color: Colors.textPrimary; elide: Text.ElideRight }
                        Text { text: exists ? "ready" : "missing"; font.pixelSize: 11; color: exists ? Colors.success : Colors.error }
                    }
                    Text { Layout.fillWidth: true; text: path; font.pixelSize: 11; color: Colors.textMuted; elide: Text.ElideMiddle }
                    Text { Layout.fillWidth: true; text: lastLoadedAt; font.pixelSize: 10; color: Colors.textMuted; elide: Text.ElideRight }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.selectedPath = path }
            }

            Rectangle {
                anchors.centerIn: parent
                width: parent.width - 24
                height: 120
                radius: 14
                color: Colors.panelSoft
                border.color: Colors.border
                visible: protoFileStore.count === 0
                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width - 32
                    spacing: 8
                    Text { Layout.fillWidth: true; text: "No proto files"; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 14; font.weight: Font.DemiBold; color: Colors.textPrimary }
                    Text { Layout.fillWidth: true; text: "Add a .proto file to reuse gRPC services."; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; font.pixelSize: 12; color: Colors.textMuted }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 92
            radius: 10
            color: Colors.panelSoft
            border.color: Colors.border
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 5
                Text { text: "Loaded gRPC schema"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Colors.textPrimary }
                Text { Layout.fillWidth: true; text: grpcController.availableServices.length + " services"; font.pixelSize: 11; color: Colors.textMuted }
                Text { Layout.fillWidth: true; text: grpcController.protoFilePath.length > 0 ? grpcController.protoFilePath : "Reflection or no proto selected"; font.pixelSize: 11; color: Colors.textMuted; elide: Text.ElideMiddle }
            }
        }

        SimpleAppButton {
            Layout.fillWidth: true
            text: "Remove Selected"
            variant: SimpleAppButton.Variant.Destructive
            enabled: selectedPath.length > 0
            onClicked: {
                protoFileStore.removeProtoFile(selectedPath)
                selectedPath = ""
            }
        }
    }
}

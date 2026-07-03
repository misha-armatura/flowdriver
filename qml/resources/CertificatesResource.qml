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
    required property var certificateStore
    required property var restController
    required property var grpcController
    required property var webSocketController

    property string selectedProfileId: certificateStore.activeProfileId
    property string fileTarget: ""
    readonly property int scrollbarGutter: 14

    FileDialog {
        id: pemDialog
        title: "Select PEM File"
        nameFilters: ["PEM files (*.pem *.crt *.cert *.key)", "All files (*)"]
        onAccepted: {
            var path = selectedFile.toString()
            if (Qt.platform.os === "windows") path = path.replace(/^(file:\/{3})/, "")
            else path = path.replace(/^(file:\/{2})/, "")
            if (fileTarget === "root") rootCaField.text = path
            else if (fileTarget === "cert") clientCertField.text = path
            else if (fileTarget === "key") clientKeyField.text = path
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            SimpleAppTextField { id: profileNameField; Layout.fillWidth: true; placeholderText: "Profile name"; text: "Local TLS" }
            SimpleAppButton {
                Layout.preferredWidth: 82
                text: "Save"
                onClicked: {
                    var protocols = ["REST", "gRPC", "WebSocket"]
                    selectedProfileId = certificateStore.saveProfile(selectedProfileId, profileNameField.text, rootCaField.text, clientCertField.text, clientKeyField.text, insecureBox.checked, protocols)
                    certificateStore.activeProfileId = selectedProfileId
                }
            }
        }

        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: 126
            clip: true
            spacing: 6
            model: certificateStore
            ScrollBar.vertical: FlowScrollBar {}
            delegate: Rectangle {
                required property string profileId
                required property string name
                required property bool active
                required property bool valid
                width: Math.max(0, ListView.view.width - root.scrollbarGutter)
                height: 42
                radius: 9
                color: root.selectedProfileId === profileId ? Colors.accentSoft : Colors.panelSoft
                border.color: active ? Colors.successBorder : (valid ? Colors.border : Colors.errorSoft)
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    Text { text: name; Layout.fillWidth: true; font.pixelSize: 12; color: Colors.textPrimary; elide: Text.ElideRight }
                    Text { text: valid ? (active ? "active" : "ready") : "missing files"; font.pixelSize: 11; color: valid ? Colors.success : Colors.error }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.selectedProfileId = profileId
                        var p = certificateStore.getProfile(profileId)
                        profileNameField.text = p.name || ""
                        rootCaField.text = p.rootCaPath || ""
                        clientCertField.text = p.clientCertPath || ""
                        clientKeyField.text = p.clientKeyPath || ""
                        insecureBox.checked = p.insecureSkipVerify || false
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Text { Layout.preferredWidth: 76; text: "Root CA"; font.pixelSize: 11; color: Colors.textMuted }
            SimpleAppTextField { id: rootCaField; Layout.fillWidth: true; placeholderText: "/path/to/ca.pem" }
            SimpleAppButton { Layout.preferredWidth: 72; text: "Pick"; variant: SimpleAppButton.Variant.Secondary; onClicked: { root.fileTarget = "root"; pemDialog.open() } }
        }

        RowLayout {
            Layout.fillWidth: true
            Text { Layout.preferredWidth: 76; text: "Client cert"; font.pixelSize: 11; color: Colors.textMuted }
            SimpleAppTextField { id: clientCertField; Layout.fillWidth: true; placeholderText: "/path/to/client.pem" }
            SimpleAppButton { Layout.preferredWidth: 72; text: "Pick"; variant: SimpleAppButton.Variant.Secondary; onClicked: { root.fileTarget = "cert"; pemDialog.open() } }
        }

        RowLayout {
            Layout.fillWidth: true
            Text { Layout.preferredWidth: 76; text: "Client key"; font.pixelSize: 11; color: Colors.textMuted }
            SimpleAppTextField { id: clientKeyField; Layout.fillWidth: true; placeholderText: "/path/to/client.key" }
            SimpleAppButton { Layout.preferredWidth: 72; text: "Pick"; variant: SimpleAppButton.Variant.Secondary; onClicked: { root.fileTarget = "key"; pemDialog.open() } }
        }

        CheckBox {
            id: insecureBox
            text: "Skip certificate verification for REST/WebSocket"
            font.pixelSize: 12
            checked: false
        }

        Text {
            Layout.fillWidth: true
            text: "ZeroMQ certificates are not supported yet by the current transport layer."
            wrapMode: Text.WordWrap
            font.pixelSize: 11
            color: Colors.textMuted
        }

        RowLayout {
            Layout.fillWidth: true
            SimpleAppButton {
                Layout.fillWidth: true
                text: "Apply"
                enabled: selectedProfileId.length > 0
                onClicked: {
                    certificateStore.activeProfileId = selectedProfileId
                    var p = certificateStore.activeProfile()
                    restController.applyCertificateProfile(p)
                    webSocketController.applyCertificateProfile(p)
                    grpcController.applyCertificateProfile(p)
                }
            }
            SimpleAppButton {
                Layout.fillWidth: true
                text: "Remove"
                variant: SimpleAppButton.Variant.Destructive
                enabled: selectedProfileId.length > 0
                onClicked: {
                    certificateStore.deleteProfile(selectedProfileId)
                    selectedProfileId = ""
                }
            }
        }
    }

}

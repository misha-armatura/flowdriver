// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "components"
import "theme"

ScrollView {
    id: root
    required property var grpcController

    Layout.fillWidth: true
    Layout.fillHeight: true
    contentWidth: availableWidth
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
    ScrollBar.vertical.policy: ScrollBar.AsNeeded
    wheelEnabled: true

    ColumnLayout {
        width: root.availableWidth
        spacing: Spacing.md

    RowLayout {
        Layout.fillWidth: true
        spacing: Spacing.md

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                text: "🌐 Endpoint"
                font.pixelSize: 12
                font.weight: Font.Medium
                color: Colors.surfaceVariantText
                leftPadding: 4
            }

            SimpleAppTextField {
                id: endpointField
                Layout.fillWidth: true
                text: grpcController.endpoint
                placeholderText: "localhost:50051"
                onTextChanged: grpcController.endpoint = text
            }
        }

        SimpleAppButton {
            id: sslButton
            Layout.preferredWidth: 140
            Layout.alignment: Qt.AlignBottom
            text: sslCheckbox.checked ? "SSL: ON" : "SSL: OFF"
            emoji: "🔒"
            variant: sslCheckbox.checked ? SimpleAppButton.Variant.Primary : SimpleAppButton.Variant.Secondary
            onClicked: {
                sslCheckbox.checked = !sslCheckbox.checked
                grpcController.useSSL = sslCheckbox.checked
            }
        }

        CheckBox {
            id: sslCheckbox
            checked: grpcController.useSSL
            visible: false
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Spacing.md

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                text: "🛠️ Service"
                font.pixelSize: 12
                font.weight: Font.Medium
                color: Colors.surfaceVariantText
                leftPadding: 4
            }

            SimpleAppComboBox {
                id: serviceCombo
                Layout.fillWidth: true
                model: grpcController.availableServices
                enabled: model.length > 0

                Component.onCompleted: {
                    if (model.length > 0) {
                        currentIndex = 0
                        grpcController.setService(model[0])
                    }
                }

                onActivated: function(index) {
                    if (model[index]) {
                        grpcController.setService(model[index])
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                text: "⚙️ Method"
                font.pixelSize: 12
                font.weight: Font.Medium
                color: Colors.surfaceVariantText
                leftPadding: 4
            }

            SimpleAppComboBox {
                id: grpcMethodCombo
                Layout.fillWidth: true
                model: grpcController.currentMethods
                enabled: serviceCombo.currentIndex >= 0 && model.length > 0
                onActivated: function(index) {
                    if (model[index]) {
                        grpcController.setMethod(model[index])
                    }
                }
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Spacing.md
        visible: serviceCombo.currentIndex >= 0 && grpcMethodCombo.currentIndex >= 0

        Rectangle {
            Layout.preferredWidth: 200
            Layout.preferredHeight: 44
            color: Colors.surfaceVariant
            border.color: Colors.outlineVariant
            border.width: 1
            radius: Spacing.radiusMd

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: Spacing.sm

                Text {
                    text: "Stream Type:"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Colors.surfaceVariantText
                }

                Text {
                    text: grpcController.currentMethodStreamType
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    color: Colors.backgroundText
                }

                Item { Layout.fillWidth: true }
            }
        }

        SimpleAppButton {
            Layout.preferredWidth: 140
            text: "Execute"
            emoji: "🚀"
            variant: SimpleAppButton.Variant.Primary
            enabled: serviceCombo.currentIndex >= 0 && 
                    grpcMethodCombo.currentIndex >= 0 &&
                    endpointField.text.length > 0 &&
                    grpcController.unaryMethodSelected &&
                    !grpcController.isLoading
            loading: grpcController.isLoading

            onClicked: {
                grpcController.executeUnary(grpcRequestBody.text)
            }
        }

        Item { Layout.fillWidth: true }
    }

    RowLayout {
        Layout.fillWidth: true
        visible: serviceCombo.currentIndex >= 0 &&
                 grpcMethodCombo.currentIndex >= 0 &&
                 !grpcController.unaryMethodSelected
        spacing: Spacing.sm

        SimpleAppButton {
            Layout.preferredWidth: 150
            text: grpcController.streamingActive ? "Streaming" : "Start Stream"
            emoji: "▶"
            variant: SimpleAppButton.Variant.Primary
            enabled: !grpcController.streamingActive && endpointField.text.length > 0
            onClicked: {
                if (grpcController.currentMethodStreamType.indexOf("Server") >= 0) {
                    grpcController.startServerStreaming(grpcRequestBody.text)
                } else if (grpcController.currentMethodStreamType.indexOf("Client") >= 0) {
                    grpcController.startClientStreaming()
                } else {
                    grpcController.startBidirectionalStreaming()
                }
            }
        }

        SimpleAppTextField {
            id: grpcStreamMessageInput
            Layout.fillWidth: true
            placeholderText: "Stream message JSON"
            enabled: grpcController.streamingActive &&
                     grpcController.currentMethodStreamType.indexOf("Server") < 0
            onAccepted: grpcSendStreamButton.clicked()
        }

        SimpleAppButton {
            id: grpcSendStreamButton
            Layout.preferredWidth: 100
            text: "Send"
            emoji: "📤"
            variant: SimpleAppButton.Variant.Secondary
            enabled: grpcStreamMessageInput.enabled && grpcStreamMessageInput.text.length > 0
            onClicked: {
                grpcController.sendStreamMessage(grpcStreamMessageInput.text)
                grpcStreamMessageInput.text = ""
            }
        }

        SimpleAppButton {
            Layout.preferredWidth: 100
            text: "Finish"
            emoji: "■"
            variant: SimpleAppButton.Variant.Secondary
            enabled: grpcController.streamingActive
            onClicked: grpcController.finishClientStream()
        }

        SimpleAppButton {
            Layout.preferredWidth: 100
            text: "Cancel"
            emoji: "✕"
            variant: SimpleAppButton.Variant.Destructive
            enabled: grpcController.streamingActive
            onClicked: grpcController.cancelStream()
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Spacing.sm

        Text {
            text: "📝 Request body (json)"
            font.pixelSize: 14
            font.weight: Font.Medium
            color: Colors.backgroundText
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 120
            color: Colors.inputBackground
            border.width: 1
            border.color: grpcRequestBody.activeFocus ? Colors.inputBorderFocused : Colors.inputBorder
            radius: Spacing.radiusMd

            ScrollView {
                anchors.fill: parent
                anchors.margins: 8

                TextArea {
                    id: grpcRequestBody
                    placeholderText: "Enter json request body..."
                    enabled: serviceCombo.currentIndex >= 0 && 
                            grpcMethodCombo.currentIndex >= 0 &&
                            endpointField.text.length > 0
                    font.family: "monospace"
                    font.pixelSize: 12
                    selectByMouse: true
                    wrapMode: TextArea.Wrap
                    background: null
                }
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        visible: sslCheckbox.checked
        columns: 2
        rowSpacing: Spacing.sm
        columnSpacing: Spacing.md

        Text {
            Layout.columnSpan: 2
            text: "🔒 SSL/TLS Certificates"
            font.pixelSize: 14
            font.weight: Font.Medium
            color: Colors.backgroundText
        }

        ColumnLayout {
            Layout.columnSpan: 2
            Layout.fillWidth: true
            spacing: Spacing.xs

            Text {
                text: "Root CA (PEM):"
                font.pixelSize: 12
                color: "#8E8E93"
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 100
                color: Colors.inputBackground
                border.width: 1
                border.color: rootCertPem.activeFocus ? Colors.inputBorderFocused : Colors.inputBorder
                radius: Spacing.radiusMd

                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 4

                    TextArea {
                        id: rootCertPem
                        placeholderText: "-----BEGIN CERTIFICATE-----\\n...\\n-----END CERTIFICATE-----"
                        font.family: "monospace"
                        font.pixelSize: 10
                        selectByMouse: true
                        wrapMode: TextArea.Wrap
                        background: null
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Spacing.xs

            Text {
                text: "Client cert (PEM, optional):"
                font.pixelSize: 12
                color: "#8E8E93"
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 100
                color: Colors.inputBackground
                border.width: 1
                border.color: clientCertPem.activeFocus ? Colors.inputBorderFocused : Colors.inputBorder
                radius: Spacing.radiusMd

                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 4

                    TextArea {
                        id: clientCertPem
                        placeholderText: "-----BEGIN CERTIFICATE-----\\n...\\n-----END CERTIFICATE-----"
                        font.family: "monospace"
                        font.pixelSize: 10
                        selectByMouse: true
                        wrapMode: TextArea.Wrap
                        background: null
                    }
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Spacing.xs

            Text {
                text: "Client key (PEM, optional):"
                font.pixelSize: 12
                color: "#8E8E93"
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 100
                color: Colors.inputBackground
                border.width: 1
                border.color: clientKeyPem.activeFocus ? Colors.inputBorderFocused : Colors.inputBorder
                radius: Spacing.radiusMd

                ScrollView {
                    anchors.fill: parent
                    anchors.margins: 4

                    TextArea {
                        id: clientKeyPem
                        placeholderText: "-----BEGIN PRIVATE KEY-----\\n...\\n-----END PRIVATE KEY-----"
                        font.family: "monospace"
                        font.pixelSize: 10
                        selectByMouse: true
                        wrapMode: TextArea.Wrap
                        background: null
                    }
                }
            }
        }

        SimpleAppButton {
            Layout.columnSpan: 2
            Layout.preferredWidth: 200
            text: "Apply SSL Credentials"
            emoji: "🔒"
            variant: SimpleAppButton.Variant.Secondary
            onClicked: grpcController.setSslPem(rootCertPem.text, clientCertPem.text, clientKeyPem.text)
        }
    }
    }
}

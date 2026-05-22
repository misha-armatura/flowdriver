// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "components"
import "theme"

ColumnLayout {
    id: root
    required property var messagesModel
    required property var webSocketController
    required property var zeroMqController
    required property int protocolIndex
    required property bool connectionActive
    required property string endpoint
    required property string zmqRole
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: Spacing.md

    RowLayout {
        Layout.fillWidth: true

        Text {
            text: "💬 Messages (" + messagesModel.count + ")"
            font.pixelSize: 16
            font.weight: Font.Medium
            color: Colors.backgroundText
        }

        Item { Layout.fillWidth: true }

        SimpleAppButton {
            Layout.preferredWidth: 80
            text: "Clear"
            emoji: "🗑️"
            variant: SimpleAppButton.Variant.Secondary
            visible: messagesModel.count > 0
            onClicked: messagesModel.clear()
        }
    }

    SplitView {
        orientation: Qt.Vertical
        Layout.fillWidth: true
        Layout.fillHeight: true

        Rectangle {
            SplitView.fillWidth: true
            SplitView.fillHeight: true
            SplitView.minimumHeight: 150
            color: "#FFFFFF"
            border.color: "#E5E5EA"
            border.width: 1
            radius: Spacing.radiusMd

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: Spacing.sm

                ListView {
                    id: messagesListView
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    model: messagesModel
                    spacing: Spacing.sm
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {}

                    // Autoscroll logic
                    onContentHeightChanged: {
                        if (atYEnd || contentHeight <= height) {
                            positionViewAtEnd();
                        }
                    }

                    property bool atYEnd: true
                    onMovementStarted: {
                        atYEnd = contentY + height >= contentHeight;
                    }

                    delegate: Rectangle {
                        width: messagesListView.width
                        height: messageColumn.height + 16
                        color: model.direction === "Sent" ? Colors.successContainer : "#f3e5f5"
                        radius: Spacing.radiusMd

                        ColumnLayout {
                            id: messageColumn
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.margins: 12
                            spacing: Spacing.xs

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Spacing.sm

                                Text {
                                    text: model.direction
                                    font.bold: true
                                    font.pixelSize: 12
                                }

                                Text {
                                    text: model.timestamp
                                    font.pixelSize: 10
                                    color: Colors.surfaceVariantText
                                }

                                Item { Layout.fillWidth: true }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: model.message
                                wrapMode: Text.Wrap
                                font.pixelSize: 13
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "No messages yet...\\nConnect and start sending messages to see them here."
                        font.pixelSize: 14
                        color: Colors.surfaceVariantText
                        horizontalAlignment: Text.AlignHCenter
                        visible: messagesListView.count === 0
                    }
                }
            }
        }

        Rectangle {
            SplitView.fillWidth: true
            SplitView.preferredHeight: 72
            SplitView.minimumHeight: 72
            color: Colors.surfaceContainer
            border.color: Colors.inputBorder
            border.width: 1
            radius: Spacing.radiusMd

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.topMargin: 12
                anchors.bottomMargin: 12
                spacing: Spacing.sm
                enabled: root.connectionActive

                Text {
                    text: "💬 Message"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Colors.surfaceVariantText
                    visible: root.protocolIndex !== 1
                }

                SimpleAppTextField {
                    id: messageInput
                    Layout.fillWidth: true
                    placeholderText: "Enter your message here..."
                    multiline: false
                    visible: root.protocolIndex !== 1
                    onAccepted: sendButton.clicked()
                }

                SimpleAppButton {
                    id: sendButton
                    Layout.preferredWidth: 100
                    text: "Send"
                    emoji: "📤"
                    variant: SimpleAppButton.Variant.Primary
                    visible: root.protocolIndex !== 1
                    enabled: messageInput.text.length > 0
                    onClicked: {
                        if (root.protocolIndex === 2) {
                            webSocketController.sendMessage(messageInput.text)
                        } else if (root.protocolIndex === 3) {
                            zeroMqController.sendMessage(root.endpoint, root.zmqRole, messageInput.text)
                        }
                        messageInput.text = ""
                    }
                }
            }
        }
    }
}

// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import FlowDriver.UI 1.0
import "components"
import "theme"

Rectangle {
    id: root
    color: Colors.background
    
    required property var appState
    required property var restController
    required property var grpcController
    required property var webSocketController
    required property var zeroMqController
    required property var authModel
    
    readonly property var connectionController: protocolCombo.currentIndex === 2 ? webSocketController : zeroMqController
    readonly property bool connectionActive: isWSorZMQ && connectionController && connectionController.isConnected
    readonly property bool requestActive: restController.isLoading || grpcController.isLoading ||
                                          webSocketController.isLoading || zeroMqController.isLoading

    readonly property bool isWSorZMQ: {
        if (protocolCombo) {
            return protocolCombo.currentIndex === 2 || protocolCombo.currentIndex === 3
        }
        return false
    }

    BodyModel { id: bodyModel }
    QueryModel { id: queryModel }
    HeadersModel { id: headersModel }

    property string currentPattern: "REQ-REP"
    property string currentRole: "REQUESTER"

    ListModel { id: messagesModel }

    FileDialog {
        id: protoFileDialog
        title: "Select Proto File"
        nameFilters: ["Proto files (*.proto)"]
        onAccepted: {
            var path = selectedFile.toString()
            if (Qt.platform.os === "windows") {
                path = path.replace(/^(file:\/{3})/,"")
            } else {
                path = path.replace(/^(file:\/{2})/,"")
            }
            grpcController.protoFilePath = path
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Spacing.lg
        spacing: Spacing.lg

        RowLayout {
            id: protocolRow
            Layout.fillWidth: true
            spacing: Spacing.md

            ColumnLayout {
                Layout.preferredWidth: 200
                spacing: 4

                Text {
                    text: "🔗 Protocol"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Colors.surfaceVariantText
                    leftPadding: 4
                }

                SimpleAppComboBox {
                    id: protocolCombo
                    Layout.fillWidth: true
                    model: ["🌐 REST", "⚡ gRPC", "🔌 WebSocket", "📡 ZeroMQ"]
                    currentIndex: 0
                    onActivated: function(index) {
                        appState.currentProtocol = ["REST", "gRPC", "WebSocket", "ZeroMQ"][index]
                    }
                }
            }

            ColumnLayout {
                Layout.preferredWidth: 180
                spacing: 4
                visible: protocolCombo.currentIndex === 0

                Text {
                    text: "📝 Method"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Colors.surfaceVariantText
                    leftPadding: 4
                }

                SimpleAppComboBox {
                    id: methodCombo
                    Layout.fillWidth: true
                    model: ["📥 GET", "📤 POST", "✏️ PUT", "🗑️ DELETE", "🔧 PATCH"]
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                visible: protocolCombo.currentIndex !== 1

                Text {
                    text: "🌐 URL"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Colors.surfaceVariantText
                    leftPadding: 4
                }

                SimpleAppTextField {
                    id: urlField
                    Layout.fillWidth: true
                    clearable: true
                    placeholderText: {
                        switch(protocolCombo.currentIndex) {
                            case 2: return "ws://localhost:8080 or wss://example.com"
                            case 3: return "tcp://127.0.0.1:5555"
                            default: return "https://api.example.com"
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                visible: protocolCombo.currentIndex === 1

                Text {
                    text: "📜 Proto File"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Colors.surfaceVariantText
                    leftPadding: 4
                }

                SimpleAppTextField {
                    id: protoFileField
                    Layout.fillWidth: true
                    text: grpcController.protoFilePath
                    readOnly: true
                    placeholderText: "Select a .proto file..."
                }
            }

            SimpleAppButton {
                Layout.preferredWidth: 120
                Layout.alignment: Qt.AlignBottom
                visible: protocolCombo.currentIndex === 1
                text: "Browse"
                emoji: "📁"
                variant: SimpleAppButton.Variant.Secondary
                onClicked: protoFileDialog.open()
            }

            SimpleAppButton {
                id: sendRequestButton
                Layout.preferredWidth: 140
                Layout.alignment: Qt.AlignBottom
                text: {
                    if (connectionActive) return "Disconnect"
                    if (isWSorZMQ) return "Connect"
                    return "Send Request"
                }
                emoji: {
                    if (connectionActive) return "🔌"
                    if (isWSorZMQ) return "🔗"
                    return "🚀"
                }
                variant: connectionActive ? SimpleAppButton.Variant.Destructive : SimpleAppButton.Variant.Primary
                loading: requestActive
                visible: protocolCombo.currentIndex !== 1
                enabled: !requestActive && urlField.text.length > 0
                         
                onClicked: {
                    if (connectionActive) {
                        connectionController.disconnect()
                        return
                    }

                    if (urlField.text.length === 0) {
                        errorBanner.showError("Please enter a URL")
                        return
                    }

                    if (protocolCombo.currentIndex === 2) {
                        webSocketController.connectToEndpoint(urlField.text)
                    } else if (protocolCombo.currentIndex === 3) {
                        zeroMqController.connectToEndpoint(
                            urlField.text,
                            zmqPatternCombo.currentText,
                            zmqRoleCombo.currentText
                        )
                    } else {
                        restController.executeRequestWithQuery(
                            methodCombo.currentValue || "GET",
                            urlField.text,
                            headersModel.headers,
                            bodyModel.content,
                            queryModel.buildQueryString()
                        )
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Spacing.md
            visible: protocolCombo.currentIndex === 3

            ColumnLayout {
                Layout.preferredWidth: 200
                spacing: 4

                Text {
                    text: "🔄 Pattern"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Colors.surfaceVariantText
                    leftPadding: 4
                }

                SimpleAppComboBox {
                    id: zmqPatternCombo
                    Layout.fillWidth: true
                    model: ["REQ-REP", "PUB-SUB", "PUSH-PULL", "DEALER-ROUTER"]
                    onActivated: function(index) {
                        var patterns = ["REQ-REP", "PUB-SUB", "PUSH-PULL", "DEALER-ROUTER"]
                        switch(patterns[index]) {
                            case "REQ-REP":
                                zmqRoleCombo.model = ["REQUESTER", "REPLIER"]
                                break
                            case "PUB-SUB":
                                zmqRoleCombo.model = ["PUBLISHER", "SUBSCRIBER"]
                                break
                            case "PUSH-PULL":
                                zmqRoleCombo.model = ["PUSHER", "PULLER"]
                                break
                            case "DEALER-ROUTER":
                                zmqRoleCombo.model = ["DEALER", "ROUTER"]
                                break
                        }
                        zmqRoleCombo.currentIndex = 0
                    }
                }
            }

            ColumnLayout {
                Layout.preferredWidth: 180
                spacing: 4

                Text {
                    text: "👤 Role"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Colors.surfaceVariantText
                    leftPadding: 4
                }

                SimpleAppComboBox {
                    id: zmqRoleCombo
                    Layout.fillWidth: true
                    model: ["REQUESTER", "REPLIER"]
                }
            }

            Item { Layout.fillWidth: true }
        }


GrpcRequestPanel {
    visible: protocolCombo.currentIndex === 1
    Layout.fillWidth: true
    Layout.fillHeight: true
    grpcController: root.grpcController
}

RestOptionsPanel {
    visible: protocolCombo.currentIndex === 0
    Layout.fillWidth: true
    Layout.fillHeight: true
    restController: root.restController
    headersModel: headersModel
    queryModel: queryModel
    bodyModel: bodyModel
    authModel: root.authModel
    errorBanner: errorBanner
}

SocketMessagesPanel {
    visible: protocolCombo.currentIndex === 2 || protocolCombo.currentIndex === 3
    Layout.fillWidth: true
    Layout.fillHeight: true
    messagesModel: messagesModel
    webSocketController: root.webSocketController
    zeroMqController: root.zeroMqController
    protocolIndex: protocolCombo.currentIndex
    connectionActive: root.connectionActive
    endpoint: urlField.text
    zmqRole: zmqRoleCombo.currentText
}
    }

    ErrorBanner {
        id: errorBanner
        autoHideDelay: 5000
    }

    Connections {
        target: restController
        function onErrorOccurred(error) {
            errorBanner.showError(error)
        }
    }

    Connections {
        target: grpcController
        function onErrorOccurred(error) {
            errorBanner.showError(error)
        }
    }

    Connections {
        target: webSocketController
        function onMessageSent(message) {
            messagesModel.append({ "direction": "Sent", "message": message, "timestamp": new Date().toLocaleTimeString() })
        }
        function onMessageReceived(message) {
            messagesModel.append({ "direction": "Received", "message": message, "timestamp": new Date().toLocaleTimeString() })
        }
        function onErrorOccurred(error) {
            errorBanner.showError(error)
        }
    }

    Connections {
        target: zeroMqController
        function onMessageSent(message) {
            messagesModel.append({ "direction": "Sent", "message": message, "timestamp": new Date().toLocaleTimeString() })
        }
        function onMessageReceived(message) {
            messagesModel.append({ "direction": "Received", "message": message, "timestamp": new Date().toLocaleTimeString() })
        }
        function onErrorOccurred(error) {
            errorBanner.showError(error)
        }
    }
}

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
    required property var flowController
    required property var restController
    required property var graphqlController
    required property var grpcController
    required property var webSocketController
    required property var zeroMqController
    required property var authModel
    required property var errorBanner
    property bool demoWorkspace: false
    readonly property int scrollbarGutter: 14
    readonly property var zeroMqRolesByPattern: ({
        "REQ-REP": ["REQUESTER", "REPLIER"],
        "PUB-SUB": ["PUBLISHER", "SUBSCRIBER"],
        "PUSH-PULL": ["PUSHER", "PULLER"],
        "DEALER-ROUTER": ["DEALER", "ROUTER"]
    })

    color: Colors.surface
    border.color: Colors.border
    border.width: 1

    BodyModel { id: restBodyModel }
    QueryModel { id: queryModel }
    HeadersModel { id: headersModel }

    FileDialog {
        id: protoFileDialog
        title: "Select Proto File"
        nameFilters: ["Proto files (*.proto)"]
        onAccepted: {
            var path = selectedFile.toString()
            if (Qt.platform.os === "windows") path = path.replace(/^(file:\/{3})/, "")
            else path = path.replace(/^(file:\/{2})/, "")
            grpcController.protoFilePath = path
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: ["REST", "GraphQL", "gRPC", "WebSocket", "ZeroMQ"]
                delegate: Rectangle {
                    required property string modelData
                    Layout.preferredWidth: modelData === "WebSocket" ? 118 : 104
                    Layout.preferredHeight: 32
                    radius: 16
                    color: flowController.currentProtocol === modelData ? Colors.accent : Colors.panelSoft
                    border.width: 1
                    border.color: flowController.currentProtocol === modelData ? Colors.accent : Colors.border
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 7
                        Rectangle { Layout.preferredWidth: 7; Layout.preferredHeight: 7; radius: 4; color: flowController.currentProtocol === modelData ? Colors.primaryText : Colors.getProtocolColor(modelData) }
                        Text { text: modelData; font.pixelSize: 12; font.weight: Font.DemiBold; color: flowController.currentProtocol === modelData ? Colors.primaryText : Colors.textPrimary }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: flowController.currentProtocol = modelData }
                }
            }
            Item { Layout.fillWidth: true }
            Text { text: "Composer"; font.pixelSize: 12; color: Colors.textMuted }
        }

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: protocolIndex(flowController.currentProtocol)

            ColumnLayout {
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    SimpleAppComboBox { id: methodCombo; Layout.preferredWidth: 118; model: ["GET", "POST", "PUT", "DELETE", "PATCH", "HEAD", "OPTIONS"] }
                    SimpleAppTextField {
                        id: restUrlField
                        Layout.fillWidth: true
                        placeholderText: "https://api.example.com"
                        clearable: true
                        text: root.demoWorkspace ? "https://api.flowdriver.dev/v1/flows/auth/events?limit=20" : ""
                    }
                    SimpleAppButton {
                        Layout.preferredWidth: 96
                        text: "Send"
                        variant: SimpleAppButton.Variant.Primary
                        enabled: restUrlField.text.length > 0 && !restController.isLoading
                        loading: restController.isLoading
                        onClicked: flowController.executeRest(methodCombo.currentText || "GET", restUrlField.text, headersModel.headers, restBodyModel.content, queryModel.buildQueryString())
                    }
                }

                TabBar {
                    id: restTabs
                    Layout.fillWidth: true
                    background: Rectangle { color: Colors.panelSoft; radius: 10 }
                    Repeater {
                        model: ["Params", "Auth", "Headers", "Body"]
                        delegate: TabButton {
                            required property string modelData
                            text: modelData
                            font.pixelSize: 12
                            background: Rectangle { color: parent.checked ? Colors.surface : "transparent"; radius: 9; border.color: parent.checked ? Colors.border : "transparent"; border.width: parent.checked ? 1 : 0 }
                            contentItem: Text { text: parent.text; color: Colors.textPrimary; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font: parent.font }
                        }
                    }
                }

                StackLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    currentIndex: restTabs.currentIndex

                    ColumnLayout {
                        spacing: 8
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Query parameters"; font.pixelSize: 13; font.weight: Font.DemiBold; color: Colors.textPrimary }
                            Item { Layout.fillWidth: true }
                            SimpleAppButton { Layout.preferredWidth: 92; text: "Add"; variant: SimpleAppButton.Variant.Secondary; onClicked: queryModel.addQuery() }
                        }
                        ListView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: queryModel
                            ScrollBar.vertical: FlowScrollBar {}
                            delegate: RowLayout {
                                required property int index
                                required property string key
                                required property string value
                                width: Math.max(0, ListView.view.width - root.scrollbarGutter)
                                spacing: 6
                                SimpleAppTextField { Layout.preferredWidth: 220; text: key; placeholderText: "Name"; onTextChanged: queryModel.setKey(index, text) }
                                SimpleAppTextField { Layout.fillWidth: true; text: value; placeholderText: "Value"; onTextChanged: queryModel.setValue(index, text) }
                                SimpleAppButton { Layout.preferredWidth: 78; text: "Remove"; variant: SimpleAppButton.Variant.Secondary; onClicked: queryModel.removeQuery(index) }
                            }
                            Text { anchors.centerIn: parent; text: "No query parameters"; color: Colors.textMuted; visible: parent.count === 0 }
                        }
                    }

                    AuthEditor { model: authModel }

                    ColumnLayout {
                        spacing: 8
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Headers"; font.pixelSize: 13; font.weight: Font.DemiBold; color: Colors.textPrimary }
                            Item { Layout.fillWidth: true }
                            SimpleAppButton { Layout.preferredWidth: 92; text: "Add"; variant: SimpleAppButton.Variant.Secondary; onClicked: headersModel.append("", "") }
                        }
                        ListView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: headersModel
                            ScrollBar.vertical: FlowScrollBar {}
                            delegate: RowLayout {
                                required property int index
                                required property string name
                                required property string value
                                width: Math.max(0, ListView.view.width - root.scrollbarGutter)
                                spacing: 6
                                SimpleAppTextField { Layout.preferredWidth: 220; text: name; placeholderText: "Name"; onTextChanged: headersModel.updateValue(index, text, value) }
                                SimpleAppTextField { Layout.fillWidth: true; text: value; placeholderText: "Value"; onTextChanged: headersModel.updateValue(index, name, text) }
                                SimpleAppButton { Layout.preferredWidth: 78; text: "Remove"; variant: SimpleAppButton.Variant.Secondary; onClicked: headersModel.remove(index) }
                            }
                            Text { anchors.centerIn: parent; text: "No headers"; color: Colors.textMuted; visible: parent.count === 0 }
                        }
                    }

                    BodyEditor { model: restBodyModel }
                }
            }

            ColumnLayout {
                spacing: 8
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    SimpleAppTextField { id: graphqlEndpointField; Layout.fillWidth: true; placeholderText: "https://api.example.com/graphql"; clearable: true }
                    SimpleAppButton {
                        Layout.preferredWidth: 96
                        text: "Execute"
                        variant: SimpleAppButton.Variant.Primary
                        enabled: graphqlEndpointField.text.length > 0 && graphqlQuery.text.trim().length > 0 && !graphqlController.isLoading
                        loading: graphqlController.isLoading
                        onClicked: flowController.executeGraphql(graphqlEndpointField.text, graphqlQuery.text, graphqlVariables.text, headersModel.headers)
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 10
                        color: Colors.panelSoft
                        border.color: Colors.border
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 6
                            Text { text: "Query"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Colors.textPrimary }
                            ScrollView {
                                id: graphqlQueryScroll
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                contentWidth: Math.max(0, availableWidth - root.scrollbarGutter)
                                ScrollBar.vertical: FlowScrollBar {}
                                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                                TextArea { id: graphqlQuery; width: Math.max(0, graphqlQueryScroll.availableWidth - root.scrollbarGutter); text: "query Example {\n  __typename\n}"; selectByMouse: true; wrapMode: TextArea.Wrap; font.family: Typography.codeFont; font.pixelSize: 12; color: Colors.textPrimary; background: null }
                            }
                        }
                    }
                    Rectangle {
                        Layout.preferredWidth: 300
                        Layout.fillHeight: true
                        radius: 10
                        color: Colors.panelSoft
                        border.color: Colors.border
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 8
                            spacing: 6
                            Text { text: "Variables"; font.pixelSize: 12; font.weight: Font.DemiBold; color: Colors.textPrimary }
                            ScrollView {
                                id: graphqlVariablesScroll
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                contentWidth: Math.max(0, availableWidth - root.scrollbarGutter)
                                ScrollBar.vertical: FlowScrollBar {}
                                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                                TextArea { id: graphqlVariables; width: Math.max(0, graphqlVariablesScroll.availableWidth - root.scrollbarGutter); text: "{}"; selectByMouse: true; wrapMode: TextArea.Wrap; font.family: Typography.codeFont; font.pixelSize: 12; color: Colors.textPrimary; background: null }
                            }
                        }
                    }
                }
            }

            ColumnLayout {
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    SimpleAppTextField { id: grpcEndpointField; Layout.fillWidth: true; placeholderText: "localhost:50051"; text: grpcController.endpoint; onTextChanged: grpcController.endpoint = text }
                    SimpleAppButton { Layout.preferredWidth: 104; text: grpcController.useSSL ? "TLS On" : "TLS Off"; variant: grpcController.useSSL ? SimpleAppButton.Variant.Primary : SimpleAppButton.Variant.Secondary; onClicked: grpcController.useSSL = !grpcController.useSSL }
                    SimpleAppButton { Layout.preferredWidth: 100; text: "Proto"; variant: SimpleAppButton.Variant.Secondary; onClicked: protoFileDialog.open() }
                    SimpleAppButton { Layout.preferredWidth: 112; text: "Reflection"; variant: SimpleAppButton.Variant.Secondary; enabled: grpcEndpointField.text.length > 0; onClicked: grpcController.loadServerReflection() }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    SimpleAppComboBox { id: serviceCombo; Layout.fillWidth: true; model: grpcController.availableServices; onActivated: function(index) { if (model[index]) grpcController.setService(model[index]) } }
                    SimpleAppComboBox { id: grpcMethodCombo; Layout.fillWidth: true; model: grpcController.currentMethods; onActivated: function(index) { if (model[index]) grpcController.setMethod(model[index]) } }
                    Rectangle { Layout.preferredWidth: 140; Layout.preferredHeight: 36; radius: 18; color: Colors.panelSoft; border.color: Colors.border; Text { anchors.centerIn: parent; text: grpcController.currentMethodStreamType; color: Colors.textSecondary; font.pixelSize: 11; font.weight: Font.DemiBold } }
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 10
                    color: Colors.panelSoft
                    border.color: Colors.border
                    ScrollView {
                        id: grpcBodyScroll
                        anchors.fill: parent
                        anchors.margins: 8
                        clip: true
                        contentWidth: Math.max(0, availableWidth - root.scrollbarGutter)
                        ScrollBar.vertical: FlowScrollBar {}
                        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                        TextArea { id: grpcBody; width: Math.max(0, grpcBodyScroll.availableWidth - root.scrollbarGutter); text: "{}"; selectByMouse: true; wrapMode: TextArea.Wrap; font.family: Typography.codeFont; font.pixelSize: 12; color: Colors.textPrimary; background: null }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    SimpleAppButton {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        text: "Invoke"
                        enabled: grpcController.unaryMethodSelected && grpcEndpointField.text.length > 0 && !grpcController.isLoading
                        loading: grpcController.isLoading
                        onClicked: flowController.executeGrpcUnary(grpcBody.text)
                    }
                    SimpleAppButton {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        text: grpcController.streamingActive ? "Streaming" : "Start Stream"
                        variant: SimpleAppButton.Variant.Secondary
                        enabled: !grpcController.unaryMethodSelected && !grpcController.streamingActive
                        onClicked: flowController.startGrpcStream(grpcBody.text)
                    }
                    SimpleAppButton {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        text: "Send Message"
                        variant: SimpleAppButton.Variant.Secondary
                        enabled: grpcController.streamingActive
                        onClicked: flowController.sendGrpcStreamMessage(grpcBody.text)
                    }
                    SimpleAppButton {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        text: "Finish"
                        variant: SimpleAppButton.Variant.Secondary
                        enabled: grpcController.streamingActive
                        onClicked: flowController.finishGrpcStream()
                    }
                    SimpleAppButton {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        text: "Cancel"
                        variant: SimpleAppButton.Variant.Destructive
                        enabled: grpcController.streamingActive
                        onClicked: flowController.cancelGrpcStream()
                    }
                }
            }

            ColumnLayout {
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    SimpleAppTextField { id: wsEndpointField; Layout.fillWidth: true; placeholderText: "ws://localhost:8080"; clearable: true }
                    SimpleAppButton { Layout.preferredWidth: 118; text: webSocketController.isConnected ? "Disconnect" : "Connect"; variant: webSocketController.isConnected ? SimpleAppButton.Variant.Destructive : SimpleAppButton.Variant.Primary; enabled: wsEndpointField.text.length > 0 || webSocketController.isConnected; onClicked: webSocketController.isConnected ? flowController.disconnectWebSocket() : flowController.connectWebSocket(wsEndpointField.text) }
                }
                Text { text: "WebSocket frame"; font.pixelSize: 13; font.weight: Font.DemiBold; color: Colors.textPrimary }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    spacing: 8
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 44; radius: 10; color: Colors.panelSoft; border.color: Colors.border
                        ScrollView {
                            id: wsFrameScroll
                            anchors.fill: parent
                            anchors.margins: 8
                            clip: true
                            contentWidth: Math.max(0, availableWidth - root.scrollbarGutter)
                            ScrollBar.vertical: FlowScrollBar {}
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                            TextArea { id: wsFrameBody; width: Math.max(0, wsFrameScroll.availableWidth - root.scrollbarGutter); placeholderText: "Message body"; selectByMouse: true; wrapMode: TextArea.Wrap; font.family: Typography.codeFont; font.pixelSize: 12; color: Colors.textPrimary; background: null }
                        }
                    }
                    SimpleAppButton { Layout.preferredWidth: 120; Layout.preferredHeight: 44; text: "Send Frame"; enabled: webSocketController.isConnected && wsFrameBody.text.length > 0; onClicked: { flowController.sendWebSocketMessage(wsFrameBody.text); wsFrameBody.text = "" } }
                }
            }

            ColumnLayout {
                spacing: 10
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    SimpleAppTextField { id: zmqEndpointField; Layout.fillWidth: true; placeholderText: "tcp://127.0.0.1:5555"; clearable: true }
                    SimpleAppComboBox { id: patternCombo; Layout.preferredWidth: 140; model: ["REQ-REP", "PUB-SUB", "PUSH-PULL", "DEALER-ROUTER"]; onActivated: roleCombo.currentIndex = 0 }
                    SimpleAppComboBox { id: roleCombo; Layout.preferredWidth: 130; model: root.zeroMqRolesByPattern[patternCombo.currentText] || ["REQUESTER", "REPLIER"] }
                    SimpleAppButton { Layout.preferredWidth: 118; text: zeroMqController.isConnected ? "Disconnect" : "Connect"; variant: zeroMqController.isConnected ? SimpleAppButton.Variant.Destructive : SimpleAppButton.Variant.Primary; enabled: zmqEndpointField.text.length > 0 || zeroMqController.isConnected; onClicked: zeroMqController.isConnected ? flowController.disconnectZeroMq() : flowController.connectZeroMq(zmqEndpointField.text, patternCombo.currentText, roleCombo.currentText) }
                }
                Text { text: "ZeroMQ frame"; font.pixelSize: 13; font.weight: Font.DemiBold; color: Colors.textPrimary }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    spacing: 8
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 44; radius: 10; color: Colors.panelSoft; border.color: Colors.border
                        ScrollView {
                            id: zmqFrameScroll
                            anchors.fill: parent
                            anchors.margins: 8
                            clip: true
                            contentWidth: Math.max(0, availableWidth - root.scrollbarGutter)
                            ScrollBar.vertical: FlowScrollBar {}
                            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                            TextArea { id: zmqFrameBody; width: Math.max(0, zmqFrameScroll.availableWidth - root.scrollbarGutter); placeholderText: "Message body"; selectByMouse: true; wrapMode: TextArea.Wrap; font.family: Typography.codeFont; font.pixelSize: 12; color: Colors.textPrimary; background: null }
                        }
                    }
                    SimpleAppButton { Layout.preferredWidth: 120; Layout.preferredHeight: 44; text: "Send Frame"; enabled: zeroMqController.isConnected && zmqFrameBody.text.length > 0; onClicked: { flowController.sendZeroMqMessage(zmqEndpointField.text, roleCombo.currentText, zmqFrameBody.text); zmqFrameBody.text = "" } }
                }
            }
        }
    }

    function protocolIndex(protocol) {
        if (protocol === "GraphQL") return 1
        if (protocol === "gRPC") return 2
        if (protocol === "WebSocket") return 3
        if (protocol === "ZeroMQ") return 4
        return 0
    }

}

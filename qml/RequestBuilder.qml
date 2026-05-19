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

        ScrollView {
            visible: protocolCombo.currentIndex === 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded
            wheelEnabled: true

            ColumnLayout {
                width: parent.parent.width  // Use ScrollView's width, not contentItem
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

        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: protocolCombo.currentIndex !== 1
            currentIndex: protocolCombo.currentIndex === 0 ? 0 : 1

            ColumnLayout {
                spacing: Spacing.md
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: protocolCombo.currentIndex === 0

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Spacing.xs

                    SimpleAppButton {
                        id: headersTab
                        Layout.preferredWidth: 100
                        text: "Headers"
                        emoji: "📋"
                        variant: tabBar.currentIndex === 0 ? SimpleAppButton.Variant.Primary : SimpleAppButton.Variant.Secondary
                        onClicked: tabBar.currentIndex = 0
                    }

                    SimpleAppButton {
                        id: bodyTab
                        Layout.preferredWidth: 100
                        text: "Body"
                        emoji: "📝"
                        variant: tabBar.currentIndex === 1 ? SimpleAppButton.Variant.Primary : SimpleAppButton.Variant.Secondary
                        onClicked: tabBar.currentIndex = 1
                    }

                    SimpleAppButton {
                        id: queryTab
                        Layout.preferredWidth: 100
                        text: "Query"
                        emoji: "🔍"
                        variant: tabBar.currentIndex === 2 ? SimpleAppButton.Variant.Primary : SimpleAppButton.Variant.Secondary
                        onClicked: tabBar.currentIndex = 2
                    }

                    SimpleAppButton {
                        id: authTab
                        Layout.preferredWidth: 100
                        text: "Auth"
                        emoji: "🔒"
                        variant: tabBar.currentIndex === 3 ? SimpleAppButton.Variant.Primary : SimpleAppButton.Variant.Secondary
                        onClicked: tabBar.currentIndex = 3
                    }

                    Item { Layout.fillWidth: true }

                    SimpleAppComboBox {
                        id: exportFormatCombo
                        Layout.preferredWidth: 140
                        Layout.alignment: Qt.AlignVCenter
                        emoji: "📄"
                        model: ["JSON", "CSV", "HTML"]
                    }

                    SimpleAppButton {
                        Layout.preferredWidth: 100
                        Layout.alignment: Qt.AlignVCenter
                        text: "Export"
                        emoji: "📊"
                        variant: SimpleAppButton.Variant.Secondary
                        onClicked: {
                            var formats = ["JSON", "CSV", "HTML"]
                            try {
                                restController.exportResponse(formats[exportFormatCombo.currentIndex])
                            } catch (error) {
                                errorBanner.showError("Export failed: " + error.toString())
                            }
                        }
                    }
                }

                TabBar {
                    id: tabBar
                    visible: false
                    currentIndex: 0
                }

                StackLayout {
                    currentIndex: tabBar.currentIndex
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    ColumnLayout {
                        spacing: Spacing.md

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "📋 Headers"
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                color: Colors.backgroundText
                            }
                            Item { Layout.fillWidth: true }
                            SimpleAppButton {
                                Layout.preferredWidth: 120
                                text: "Add Header"
                                emoji: "➕"
                                variant: SimpleAppButton.Variant.Secondary
                                onClicked: headersModel.append("", "")
                            }
                        }

                        Item {
                            id: headersTable
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true

                            property int rowH: 44
                            property int headerH: 36
                            property int padCell: 12
                            property int colSep: 1
                            property int colCheck: 40
                            property int colKey: 220
                            property int colActions: 56
                            readonly property int colValue: Math.max(
                                80, width - (colCheck + colKey + colActions + colSep * 3)  // scrollbar handled by spacer
                            )

                            Rectangle {
                                id: headersFrame
                                anchors.fill: parent
                                color: "transparent"
                                border.color: Colors.inputBorder
                                border.width: 1
                                radius: Spacing.radiusMd
                                antialiasing: true

                                Rectangle {
                                    id: headersInner
                                    anchors.fill: parent
                                    anchors.margins: headersFrame.border.width
                                    radius: Math.max(0, headersFrame.radius - headersFrame.border.width)
                                    color: Colors.surface
                                    clip: true

                                    ColumnLayout {
                                        anchors.fill: parent
                                        spacing: 0

                                        Rectangle {
                                            Layout.fillWidth: true
                                            height: headersTable.headerH
                                            color: Colors.surfaceVariant
                                            radius: headersInner.radius
                                            clip: true

                                            RowLayout {
                                                anchors.fill: parent
                                                spacing: 0

                                                Item { Layout.preferredWidth: headersTable.colCheck }
                                                Rectangle { Layout.preferredWidth: headersTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                Item {
                                                    Layout.preferredWidth: headersTable.colKey
                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        anchors.left: parent.left
                                                        anchors.leftMargin: headersTable.padCell
                                                        text: "Key"
                                                        font.pixelSize: 12
                                                        font.weight: Font.Medium
                                                        color: Colors.backgroundText
                                                        elide: Text.ElideRight
                                                    }
                                                }

                                                Rectangle { Layout.preferredWidth: headersTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                Item {
                                                    Layout.preferredWidth: headersTable.colValue
                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        anchors.left: parent.left
                                                        anchors.leftMargin: headersTable.padCell
                                                        text: "Value"
                                                        font.pixelSize: 12
                                                        font.weight: Font.Medium
                                                        color: Colors.backgroundText
                                                        elide: Text.ElideRight
                                                    }
                                                }

                                                Rectangle { Layout.preferredWidth: headersTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                Item { Layout.preferredWidth: headersTable.colActions }

                                                // Spacer = current vertical scrollbar width (keeps header == rows)
                                                Item { Layout.preferredWidth: (vbar.visible ? vbar.width : 0) }
                                            }

                                            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: Colors.outlineVariant }
                                        }

                                        ScrollView {
                                            id: sv
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            clip: true
                                            background: null

                                            leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
                                            contentWidth: availableWidth

                                            ScrollBar.vertical: ScrollBar {
                                                id: vbar
                                                policy: ScrollBar.AsNeeded
                                                interactive: true
                                            }

                                            // IMPORTANT: use Column, not ColumnLayout, and give it width
                                            Column {
                                                id: headersContent
                                                width: sv.availableWidth
                                                spacing: 0

                                                Repeater {
                                                    id: headersRepeater
                                                    model: headersModel

                                                    Rectangle {
                                                        width: parent.width
                                                        height: headersTable.rowH
                                                        color: index % 2 ? Colors.surfaceVariant : "transparent"

                                                        RowLayout {
                                                            anchors.fill: parent
                                                            spacing: 0

                                                            Item {
                                                                Layout.preferredWidth: headersTable.colCheck
                                                                Layout.fillHeight: true
                                                                CheckBox {
                                                                    anchors.centerIn: parent
                                                                    checked: model.enabled !== undefined ? model.enabled : true
                                                                    onCheckedChanged: if (headersModel && index >= 0)
                                                                        headersModel.setData(headersModel.index(index, 0), checked, headersModel.EnabledRole)
                                                                }
                                                            }

                                                            Rectangle { Layout.preferredWidth: headersTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                            Item {
                                                                Layout.preferredWidth: headersTable.colKey
                                                                Layout.fillHeight: true
                                                                TextField {
                                                                    anchors.fill: parent
                                                                    anchors.leftMargin: headersTable.padCell
                                                                    placeholderText: "Header name"
                                                                    text: model.name || ""
                                                                    font.pixelSize: 13
                                                                    color: Colors.backgroundText
                                                                    background: null
                                                                    selectByMouse: true
                                                                    onTextChanged: if (headersModel && index >= 0)
                                                                        headersModel.setData(headersModel.index(index, 0), text, headersModel.NameRole)
                                                                }
                                                            }

                                                            Rectangle { Layout.preferredWidth: headersTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                            Item {
                                                                Layout.preferredWidth: headersTable.colValue
                                                                Layout.fillHeight: true
                                                                TextField {
                                                                    anchors.fill: parent
                                                                    anchors.leftMargin: headersTable.padCell
                                                                    placeholderText: "Header value"
                                                                    text: model.value || ""
                                                                    font.pixelSize: 13
                                                                    color: Colors.backgroundText
                                                                    background: null
                                                                    selectByMouse: true
                                                                    onTextChanged: if (headersModel && index >= 0)
                                                                        headersModel.setData(headersModel.index(index, 0), text, headersModel.ValueRole)
                                                                }
                                                            }

                                                            Rectangle { Layout.preferredWidth: headersTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                            Item {
                                                                Layout.preferredWidth: headersTable.colActions
                                                                Layout.fillHeight: true
                                                                Button {
                                                                    anchors.fill: parent
                                                                    text: "🗑️"
                                                                    flat: true
                                                                    padding: 0
                                                                    leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0
                                                                    onClicked: headersModel.remove(index)
                                                                    background: Rectangle {
                                                                        anchors.fill: parent
                                                                        anchors.margins: 4
                                                                        radius: 8
                                                                        color: parent.hovered ? Colors.errorContainer : "transparent"
                                                                    }
                                                                }
                                                            }
                                                        }

                                                        Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: Colors.outlineVariant }
                                                    }
                                                }

                                                Item {
                                                    width: parent.width
                                                    height: 100
                                                    visible: headersRepeater.count === 0
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: "No headers added yet.\nClick 'Add Header' to get started."
                                                        color: Colors.surfaceVariantText
                                                        font.pixelSize: 14
                                                        horizontalAlignment: Text.AlignHCenter
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    BodyEditor {
                        id: bodyEditor
                        model: bodyModel
                        clip: true
                    }

                    ColumnLayout {
                        spacing: Spacing.md

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "🔍 Query Parameters"
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                color: Colors.backgroundText
                            }
                            Item { Layout.fillWidth: true }
                            SimpleAppButton {
                                Layout.preferredWidth: 140
                                text: "Add Parameter"
                                emoji: "➕"
                                variant: SimpleAppButton.Variant.Secondary
                                onClicked: queryModel.addQuery()
                            }
                        }

                        Item {
                            id: queryTable
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true

                            property int rowH: 44
                            property int headerH: 36
                            property int padCell: 12
                            property int colSep: 1
                            property int colCheck: 40
                            property int colKey: 220
                            property int colActions: 56
                            readonly property int colValue: Math.max(
                                80, width - (colCheck + colKey + colActions + colSep * 3)
                            )

                            Rectangle {
                                id: queryFrame
                                anchors.fill: parent
                                color: "transparent"
                                border.color: Colors.inputBorder
                                border.width: 1
                                radius: Spacing.radiusMd
                                antialiasing: true

                                Rectangle {
                                    id: queryInner
                                    anchors.fill: parent
                                    anchors.margins: queryFrame.border.width
                                    radius: Math.max(0, queryFrame.radius - queryFrame.border.width)
                                    color: Colors.inputBackground
                                    clip: true

                                    ColumnLayout {
                                        anchors.fill: parent
                                        spacing: 0

                                        Rectangle {
                                            Layout.fillWidth: true
                                            height: queryTable.headerH
                                            color: Colors.surfaceVariant
                                            radius: queryInner.radius
                                            clip: true

                                            RowLayout {
                                                anchors.fill: parent
                                                spacing: 0

                                                Item { Layout.preferredWidth: queryTable.colCheck }
                                                Rectangle { Layout.preferredWidth: queryTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                Item {
                                                    Layout.preferredWidth: queryTable.colKey
                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        anchors.left: parent.left
                                                        anchors.leftMargin: queryTable.padCell
                                                        text: "Key"
                                                        font.pixelSize: 12
                                                        font.weight: Font.Medium
                                                        color: Colors.backgroundText
                                                        elide: Text.ElideRight
                                                    }
                                                }

                                                Rectangle { Layout.preferredWidth: queryTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                Item {
                                                    Layout.preferredWidth: queryTable.colValue
                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        anchors.left: parent.left
                                                        anchors.leftMargin: queryTable.padCell
                                                        text: "Value"
                                                        font.pixelSize: 12
                                                        font.weight: Font.Medium
                                                        color: Colors.backgroundText
                                                        elide: Text.ElideRight
                                                    }
                                                }

                                                Rectangle { Layout.preferredWidth: queryTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                Item { Layout.preferredWidth: queryTable.colActions }

                                                // Spacer = actual scrollbar width
                                                Item { Layout.preferredWidth: (vqbar.visible ? vqbar.width : 0) }
                                            }

                                            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: Colors.outlineVariant }
                                        }

                                        ScrollView {
                                            id: sqv
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            clip: true
                                            background: null

                                            leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
                                            contentWidth: availableWidth

                                            ScrollBar.vertical: ScrollBar {
                                                id: vqbar
                                                policy: ScrollBar.AsNeeded
                                                interactive: true
                                            }

                                            Column {
                                                id: queryContent
                                                width: sqv.availableWidth
                                                spacing: 0

                                                Repeater {
                                                    id: queryRepeater
                                                    model: queryModel

                                                    Rectangle {
                                                        width: parent.width
                                                        height: queryTable.rowH
                                                        color: index % 2 ? Colors.surfaceVariant : "transparent"

                                                        RowLayout {
                                                            anchors.fill: parent
                                                            spacing: 0

                                                            Item {
                                                                Layout.preferredWidth: queryTable.colCheck
                                                                Layout.fillHeight: true
                                                                CheckBox {
                                                                    anchors.centerIn: parent
                                                                    checked: model.enabled !== undefined ? model.enabled : true
                                                                    onCheckedChanged: queryModel.setData(
                                                                        queryModel.index(index, 0), checked, queryModel.EnabledRole
                                                                    )
                                                                }
                                                            }

                                                            Rectangle { Layout.preferredWidth: queryTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                            Item {
                                                                Layout.preferredWidth: queryTable.colKey
                                                                Layout.fillHeight: true
                                                                TextField {
                                                                    anchors.fill: parent
                                                                    anchors.leftMargin: queryTable.padCell
                                                                    placeholderText: "Parameter key"
                                                                    text: model.key || ""
                                                                    font.pixelSize: 13
                                                                    color: Colors.backgroundText
                                                                    background: null
                                                                    selectByMouse: true
                                                                    onTextChanged: if (queryModel && index >= 0)
                                                                        queryModel.setData(queryModel.index(index, 0), text, queryModel.KeyRole)
                                                                }
                                                            }

                                                            Rectangle { Layout.preferredWidth: queryTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                            Item {
                                                                Layout.preferredWidth: queryTable.colValue
                                                                Layout.fillHeight: true
                                                                TextField {
                                                                    anchors.fill: parent
                                                                    anchors.leftMargin: queryTable.padCell
                                                                    placeholderText: "Parameter value"
                                                                    text: model.value || ""
                                                                    font.pixelSize: 13
                                                                    color: Colors.backgroundText
                                                                    background: null
                                                                    selectByMouse: true
                                                                    onTextChanged: if (queryModel && index >= 0)
                                                                        queryModel.setData(queryModel.index(index, 0), text, queryModel.ValueRole)
                                                                }
                                                            }

                                                            Rectangle { Layout.preferredWidth: queryTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                            Item {
                                                                Layout.preferredWidth: queryTable.colActions
                                                                Layout.fillHeight: true
                                                                Button {
                                                                    anchors.fill: parent
                                                                    text: "🗑️"
                                                                    flat: true
                                                                    padding: 0
                                                                    leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0
                                                                    onClicked: queryModel.removeQuery(index)
                                                                    background: Rectangle {
                                                                        anchors.fill: parent
                                                                        anchors.margins: 4
                                                                        radius: 8
                                                                        color: parent.hovered ? Colors.errorContainer : "transparent"
                                                                    }
                                                                }
                                                            }
                                                        }

                                                        Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: Colors.outlineVariant }
                                                    }
                                                }

                                                Item {
                                                    width: parent.width
                                                    height: 100
                                                    visible: queryRepeater.count === 0
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: "No query parameters added yet.\nClick 'Add Parameter' to get started."
                                                        color: Colors.surfaceVariantText
                                                        font.pixelSize: 14
                                                        horizontalAlignment: Text.AlignHCenter
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    AuthEditor {
                        id: authEditor
                        model: authModel
                        clip: true
                    }
                }
            }


            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Spacing.md
                visible: protocolCombo.currentIndex === 2 || protocolCombo.currentIndex === 3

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
                            enabled: connectionActive

                            Text {
                                text: "💬 Message"
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                color: Colors.surfaceVariantText
                                visible: protocolCombo.currentIndex !== 1
                            }

                            SimpleAppTextField {
                                id: messageInput
                                Layout.fillWidth: true
                                placeholderText: "Enter your message here..."
                                multiline: false
                                visible: protocolCombo.currentIndex !== 1
                                onAccepted: sendButton.clicked()
                            }

                            SimpleAppButton {
                                id: sendButton
                                Layout.preferredWidth: 100
                                text: "Send"
                                emoji: "📤"
                                variant: SimpleAppButton.Variant.Primary
                                visible: protocolCombo.currentIndex !== 1
                                enabled: messageInput.text.length > 0
                                onClicked: {
                                    if (protocolCombo.currentIndex === 2) {
                                        webSocketController.sendMessage(messageInput.text)
                                    } else if (protocolCombo.currentIndex === 3) {
                                        zeroMqController.sendMessage(urlField.text, zmqRoleCombo.currentText, messageInput.text)
                                    }
                                    messageInput.text = ""
                                }
                            }
                        }
                    }
                }
            }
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

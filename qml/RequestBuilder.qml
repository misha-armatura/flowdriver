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
    
    required property RequestManager requestManager
    

    readonly property bool isWSorZMQ: {
        if (protocolCombo) {
            return protocolCombo.currentIndex === 2 || protocolCombo.currentIndex === 3  // Websocket or zeromq
        }
        return false
    }

    // Models
    BodyModel { id: bodyModel }
    QueryModel { id: queryModel }
    HeadersModel { id: headersModel }

    // Zeromq properties
    property string currentPattern: "REQ-REP"
    property string currentRole: "REQUESTER"

    // Messages model
    ListModel { id: messagesModel }

    // File dialog for proto files
    FileDialog {
        id: protoFileDialog
        title: "Select Proto File"
        nameFilters: ["Proto files (*.proto)"]
        onAccepted: {
            var path = selectedFile.toString()
            // Handle both windows and unix paths
            if (Qt.platform.os === "windows") {
                // Remove file:/// for windows
                path = path.replace(/^(file:\/{3})/,"")
            } else {
                // For unix, keep the leading slash
                path = path.replace(/^(file:\/{2})/,"")
            }
            requestManager.protoFilePath = path
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Spacing.lg
        spacing: Spacing.lg
        
        // Error banner
        ErrorBanner {
            id: errorBanner
            Layout.fillWidth: true
            autoHideDelay: 5000
            z: 1000
        }
        
        // Protocol selection row
        RowLayout {
            id: protocolRow
            Layout.fillWidth: true
            spacing: Spacing.md
            rotation: 0
            
            Component.onCompleted: {
                //rotation = 0  // Force reset
            }
            
            onXChanged: console.log("ProtocolRow X changed to:", x)
            onYChanged: console.log("ProtocolRow Y changed to:", y)
            onRotationChanged: {
                //rotation = 0
            }
            
            SimpleAppComboBox {
                id: protocolCombo
                Layout.preferredWidth: 200
                Layout.alignment: Qt.AlignBottom
                label: "Protocol"
                emoji: "🔗"
                model: ["🌐 REST", "⚡ gRPC", "🔌 WebSocket", "📡 ZeroMQ"]
                currentIndex: 0
                
                onXChanged: console.log("ProtocolCombo X changed to:", x)
                onYChanged: console.log("ProtocolCombo Y changed to:", y)

                onActivated: function(index) {
                    requestManager.currentProtocol = ["REST", "gRPC", "WebSocket", "ZeroMQ"][index]
                }
            }

            SimpleAppComboBox {
                id: methodCombo
                Layout.preferredWidth: 180
                Layout.alignment: Qt.AlignBottom
                label: "Method"
                emoji: "📝"
                model: ["📥 GET", "📤 POST", "✏️ PUT", "🗑️ DELETE", "🔧 PATCH"]
                visible: protocolCombo.currentIndex === 0  // REST
            }

            SimpleAppTextField {
                id: urlField
                Layout.fillWidth: true
                visible: protocolCombo.currentIndex !== 1  // not grpc
                label: "URL"
                emoji: "🌐"
                clearable: true
                placeholderText: {
                    switch(protocolCombo.currentIndex) {
                        case 2: return "ws://localhost:8080 or wss://example.com"  // Websocket
                        case 3: return "tcp://127.0.0.1:5555"  // zeromq
                        default: return "https://api.example.com"  // REST
                    }
                }
                
                // onXChanged: console.log("URLField X changed to:", x, "parent rotation:", parent.rotation)
                // onYChanged: console.log("URLField Y changed to:", y, "parent rotation:", parent.rotation)
                // onRotationChanged: console.log("URLField ROTATION changed to:", rotation)
                
                Timer {
                    interval: 1000
                    repeat: true
                    running: true
                    onTriggered: {
                        //console.log("URLField position check - x:", urlField.x, "y:", urlField.y, "rotation:", urlField.rotation)
                        //console.log("ProtocolRow rotation:", protocolRow.rotation)
                    }
                }
            }

            // Proto file selection for grpc - moved to same row as protocol
            SimpleAppTextField {
                id: protoFileField
                Layout.fillWidth: true
                visible: protocolCombo.currentIndex === 1  // grpc
                label: "Proto File"
                emoji: "📜"
                text: requestManager.protoFilePath
                readOnly: true
                placeholderText: "Select a .proto file..."
            }
            SimpleAppButton {
                Layout.preferredWidth: 120
                Layout.alignment: Qt.AlignBottom
                visible: protocolCombo.currentIndex === 1  // grpc
                text: "Browse"
                emoji: "📁"
                variant: SimpleAppButton.Variant.Secondary
                onClicked: protoFileDialog.open()
            }

            // Connect/Send button
            SimpleAppButton {
                Layout.preferredWidth: 140
                Layout.alignment: Qt.AlignBottom
                text: {
                    if (requestManager.isConnected) return "Disconnect"
                    if (isWSorZMQ) return "Connect"
                    return "Send Request"
                }
                emoji: {
                    if (requestManager.isConnected) return "🔌"
                    if (isWSorZMQ) return "🔗"
                    return "🚀"
                }
                variant: requestManager.isConnected ? SimpleAppButton.Variant.Destructive : SimpleAppButton.Variant.Primary
                loading: requestManager.isLoading
                visible: protocolCombo.currentIndex !== 1  // not grpc
                enabled: !requestManager.isLoading && urlField.text.length > 0
                         
                onClicked: {
                    if (requestManager) {
                        if (requestManager.isConnected) {
                            requestManager.disconnect()
                            return
                        }

                        // basic url validation
                        if (urlField.text.length === 0) {
                            errorBanner.showError("Please enter a URL")
                            return
                        }

                        if (protocolCombo.currentIndex === 2) {  // Websocket
                            requestManager.connectWebSocket(urlField.text)
                        } else if (protocolCombo.currentIndex === 3) {  // zeromq
                            requestManager.connectZMQ(
                                urlField.text,
                                zmqPatternCombo.currentText,
                                zmqRoleCombo.currentText
                            )
                        } else if (protocolCombo.currentIndex === 1) {  // grpc
                            requestManager.executeGrpcRequest()
                        } else {  // REST
                            requestManager.executeRequest(
                                methodCombo.currentValue || "GET",
                                urlField.text,
                                headersModel.headers,
                                bodyModel.content
                            )
                        }
                    }
                }
            }
        }

        // Zeromq pattern/role selection (only visible for zeromq)
        RowLayout {
            Layout.fillWidth: true
            spacing: Spacing.md
            visible: protocolCombo.currentIndex === 3  // zeromq

            SimpleAppComboBox {
                id: zmqPatternCombo
                Layout.preferredWidth: 200
                label: "Pattern"
                emoji: "🔄"
                model: ["REQ-REP", "PUB-SUB", "PUSH-PULL", "DEALER-ROUTER"]
                onActivated: function(index) {
                    // Update the role combo box based on the selected pattern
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

            SimpleAppComboBox {
                id: zmqRoleCombo
                Layout.preferredWidth: 180
                label: "Role"
                emoji: "👤"
                model: ["REQUESTER", "REPLIER"]  // default for REQ-REP
            }

            Item { Layout.fillWidth: true }  // spacer
        }

        // GRPC controls - wrapped in scrollview
        ScrollView {
            visible: protocolCombo.currentIndex === 1  // grpc
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth  // Ensure content fills full width
            clip: true

            ColumnLayout {
                width: parent.parent.width  // Use ScrollView's width, not contentItem
                spacing: Spacing.md


            // Endpoint configuration
            RowLayout {
                Layout.fillWidth: true
                spacing: Spacing.md

                SimpleAppTextField {
                    id: endpointField
                    Layout.fillWidth: true
                    label: "Endpoint"
                    emoji: "🌐"
                    text: requestManager.grpcEndpoint
                    placeholderText: "localhost:50051"
                    onTextChanged: requestManager.grpcEndpoint = text
                }

                SimpleAppButton {
                    Layout.preferredWidth: 140
                    Layout.alignment: Qt.AlignBottom
                    text: sslCheckbox.checked ? "SSL: ON" : "SSL: OFF"
                    emoji: "🔒"
                    variant: sslCheckbox.checked ? SimpleAppButton.Variant.Primary : SimpleAppButton.Variant.Secondary
                    onClicked: {
                        sslCheckbox.checked = !sslCheckbox.checked
                        requestManager.grpcUseSSL = sslCheckbox.checked
                    }
                }
                
                CheckBox {
                    id: sslCheckbox
                    checked: requestManager.grpcUseSSL
                    visible: false  // Hidden, controlled by button
                }
            }

            // GRPC service and method selection
            RowLayout {
                Layout.fillWidth: true
                spacing: Spacing.md

                SimpleAppComboBox {
                    id: serviceCombo
                    Layout.fillWidth: true
                    label: "Service"
                    emoji: "🛠️"
                    model: requestManager.availableGrpcServices
                    enabled: model.length > 0
                    placeholderText: model.length === 0 ? "Load .proto file first" : "Select service..."
                    
                    Component.onCompleted: {
                        if (model.length > 0) {
                            currentIndex = 0
                            requestManager.setGrpcService(model[0])
                        }
                    }
                    
                    onActivated: function(index) {
                        if (model[index]) {
                            requestManager.setGrpcService(model[index])
                        }
                    }
                }

                SimpleAppComboBox {
                    id: grpcMethodCombo
                    Layout.fillWidth: true
                    label: "Method"
                    emoji: "⚙️"
                    model: requestManager.currentGrpcMethods
                    enabled: serviceCombo.currentIndex >= 0 && model.length > 0
                    placeholderText: serviceCombo.currentIndex < 0 ? "Select service first" : "Select method..."
                    onActivated: function(index) {
                        if (model[index]) {
                            requestManager.setGrpcMethod(model[index])
                        }
                    }
                }
            }

            // Method stream type display and controls
            RowLayout {
                Layout.fillWidth: true
                spacing: Spacing.md
                visible: serviceCombo.currentIndex >= 0 && grpcMethodCombo.currentIndex >= 0
                
                // Stream Type Display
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
                            text: requestManager.currentMethodStreamType
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: Colors.backgroundText
                        }
                        
                        Item { Layout.fillWidth: true }
                    }
                }
                
                // GRPC execute button
                SimpleAppButton {
                    Layout.preferredWidth: 140
                    text: "Execute"
                    emoji: "🚀"
                    variant: SimpleAppButton.Variant.Primary
                    enabled: serviceCombo.currentIndex >= 0 && 
                            grpcMethodCombo.currentIndex >= 0 &&
                            endpointField.text.length > 0 &&
                            !requestManager.isLoading
                    loading: requestManager.isLoading
                    
                    onClicked: {
                        requestManager.executeGrpcRequest(grpcRequestBody.text)
                    }
                }
                
                Item { Layout.fillWidth: true }
            }

            // Request body editor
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

            // SSL credentials (PEM) — optional
            GridLayout {
                Layout.fillWidth: true
                visible: sslCheckbox.checked
                columns: 2
                rowSpacing: Spacing.sm
                columnSpacing: Spacing.md
                
                Text {
                    Layout.columnSpan: 2
                    text: "🔒 SSL/TLS Certificates"
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: Colors.backgroundText
                }

                // Root CA - takes full width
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
                        Layout.preferredHeight: 140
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
                
                // Client cert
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
                        Layout.preferredHeight: 140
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
                
                // Client key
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
                        Layout.preferredHeight: 140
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
                    onClicked: requestManager.setGrpcSslPem(rootCertPem.text, clientCertPem.text, clientKeyPem.text)
                }
            }

                // Status label
                Text {
                    text: {
                        if (!serviceCombo.model || !serviceCombo.model.length) return "⚠️ Please load a proto file first"
                        if (!grpcMethodCombo.model || !grpcMethodCombo.model.length) return "⚠️ Please select a service"
                        if (endpointField.text === "") return "⚠️ Please enter grpc endpoint"
                        if (requestManager.grpcStreamingActive) return "🔄 Stream active"
                        return "✅ Ready for grpc operations"
                    }
                    color: text.includes("⚠️") ? Colors.error : (text.includes("🔄") ? Colors.warning : Colors.success)
                    visible: text !== ""
                    font.pixelSize: 12
                    font.italic: true
                }
            }
        }

        // Stack for different protocol views
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: protocolCombo.currentIndex === 0 ? 0 : 1

            // Rest view
            ColumnLayout {
                spacing: Spacing.md
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: protocolCombo.currentIndex === 0
                
                // Custom tab bar using SimpleAppButtons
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
                    
                    // Export controls in the same row
                    SimpleAppComboBox {
                        id: exportFormatCombo
                        Layout.preferredWidth: 140
                        Layout.alignment: Qt.AlignVCenter
                        // No label - inline with Export button
                        emoji: "📄"
                        model: ["JSON", "CSV", "PDF", "HTML"]
                    }

                    SimpleAppButton {
                        Layout.preferredWidth: 100
                        Layout.alignment: Qt.AlignVCenter
                        text: "Export"
                        emoji: "📊"
                        variant: SimpleAppButton.Variant.Secondary
                        onClicked: {
                            // Check if there is a response to export
                            if (!requestManager.hasResponse) {
                                errorBanner.showError("No response data to export. Make a request first.")
                                return
                            }
                            
                            var formats = ["JSON", "CSV", "PDF", "HTML"]
                            try {
                                requestManager.exportResponse(formats[exportFormatCombo.currentIndex])
                            } catch (error) {
                                errorBanner.showError("Export failed: " + error.toString())
                            }
                        }
                    }
                }

                // Hidden tabbar for state management
                TabBar {
                    id: tabBar
                    visible: false
                    currentIndex: 0
                }

                StackLayout {
                    currentIndex: tabBar.currentIndex
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    
                    // Custom headers editor - Postman-style table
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
                                onClicked: {
                                    headersModel.append("", "")
                                }
                            }
                        }

                        // Postman-style table with header row
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            color: Colors.surface
                            border.color: Colors.inputBorder
                            border.width: 1
                            radius: Spacing.radiusMd

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 0

                                // Table header
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 36
                                    color: Colors.surfaceVariant
                                    radius: Spacing.radiusMd

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 12
                                        spacing: 0

                                        // Checkbox column header
                                        Item {
                                            Layout.preferredWidth: 40
                                        }

                                        // Vertical separator
                                        Rectangle {
                                            Layout.preferredWidth: 1
                                            Layout.fillHeight: true
                                            color: Colors.outlineVariant
                                        }

                                        // Key column header
                                        Text {
                                            Layout.fillWidth: true
                                            Layout.preferredWidth: 200
                                            Layout.leftMargin: 12
                                            text: "Key"
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Colors.surfaceVariantText
                                        }

                                        // Vertical separator
                                        Rectangle {
                                            Layout.preferredWidth: 1
                                            Layout.fillHeight: true
                                            color: Colors.outlineVariant
                                        }

                                        // Value column header
                                        Text {
                                            Layout.fillWidth: true
                                            Layout.leftMargin: 12
                                            text: "Value"
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Colors.surfaceVariantText
                                        }

                                        // Vertical separator
                                        Rectangle {
                                            Layout.preferredWidth: 1
                                            Layout.fillHeight: true
                                            color: Colors.outlineVariant
                                        }

                                        // Actions column header
                                        Item {
                                            Layout.preferredWidth: 50
                                        }
                                    }
                                }

                                // Horizontal separator
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 1
                                    color: Colors.outlineVariant
                                }

                                // Table content
                                ScrollView {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true

                                    ColumnLayout {
                                        width: parent.width
                                        spacing: 0

                                        Repeater {
                                            model: headersModel

                                            Rectangle {
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: 44
                                                color: index % 2 === 0 ? "transparent" : Colors.surfaceVariant

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 12
                                                    anchors.rightMargin: 12
                                                    spacing: 0

                                                    // Checkbox
                                                    CheckBox {
                                                        Layout.preferredWidth: 40
                                                        checked: model.enabled !== undefined ? model.enabled : true
                                                        onCheckedChanged: {
                                                            if (headersModel && index >= 0) {
                                                                headersModel.setData(headersModel.index(index, 0), checked, headersModel.EnabledRole)
                                                            }
                                                        }
                                                    }

                                                    // Vertical separator
                                                    Rectangle {
                                                        Layout.preferredWidth: 1
                                                        Layout.fillHeight: true
                                                        color: Colors.outlineVariant
                                                    }

                                                    // Key input
                                                    TextField {
                                                        Layout.fillWidth: true
                                                        Layout.preferredWidth: 200
                                                        Layout.leftMargin: 8
                                                        Layout.rightMargin: 8
                                                        placeholderText: "Header name"
                                                        text: model.name || ""
                                                        font.pixelSize: 13
                                                        background: null
                                                        selectByMouse: true
                                                        onTextChanged: {
                                                            if (headersModel && index >= 0) {
                                                                headersModel.setData(headersModel.index(index, 0), text, headersModel.NameRole)
                                                            }
                                                        }
                                                    }

                                                    // Vertical separator
                                                    Rectangle {
                                                        Layout.preferredWidth: 1
                                                        Layout.fillHeight: true
                                                        color: Colors.outlineVariant
                                                    }

                                                    // Value input
                                                    TextField {
                                                        Layout.fillWidth: true
                                                        Layout.leftMargin: 8
                                                        Layout.rightMargin: 8
                                                        placeholderText: "Header value"
                                                        text: model.value || ""
                                                        font.pixelSize: 13
                                                        background: null
                                                        selectByMouse: true
                                                        onTextChanged: {
                                                            if (headersModel && index >= 0) {
                                                                headersModel.setData(headersModel.index(index, 0), text, headersModel.ValueRole)
                                                            }
                                                        }
                                                    }

                                                    // Vertical separator
                                                    Rectangle {
                                                        Layout.preferredWidth: 1
                                                        Layout.fillHeight: true
                                                        color: Colors.outlineVariant
                                                    }

                                                    // Delete button
                                                    Button {
                                                        Layout.preferredWidth: 50
                                                        Layout.preferredHeight: 32
                                                        text: "🗑️"
                                                        flat: true
                                                        onClicked: {
                                                            headersModel.remove(index)
                                                        }
                                                        background: Rectangle {
                                                            color: parent.hovered ? Colors.error : "transparent"
                                                            opacity: parent.hovered ? 0.1 : 0
                                                            radius: 4
                                                        }
                                                    }
                                                }

                                                // Bottom border for each row
                                                Rectangle {
                                                    anchors.bottom: parent.bottom
                                                    anchors.left: parent.left
                                                    anchors.right: parent.right
                                                    height: 1
                                                    color: Colors.outlineVariant
                                                }
                                            }
                                        }

                                        // Empty state
                                        Item {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 100
                                            visible: headersModel.rowCount() === 0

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
                    
                    BodyEditor { 
                        id: bodyEditor
                        model: bodyModel 
                        clip: true
                    }
                    
                    // Custom query editor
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
                                onClicked: {
                                    queryModel.addQuery()
                                }
                            }
                        }

                        // Postman-style table
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            color: Colors.inputBackground
                            border.color: Colors.inputBorder
                            border.width: 1
                            radius: Spacing.radiusMd

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 0

                                // Table header
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 36
                                    color: Colors.surfaceVariant
                                    radius: Spacing.radiusMd

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        height: parent.height / 2
                                        color: Colors.surfaceVariant
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 8
                                        anchors.rightMargin: 8
                                        spacing: 0

                                        Item {
                                            Layout.preferredWidth: 40
                                        }

                                        Rectangle {
                                            Layout.preferredWidth: 1
                                            Layout.fillHeight: true
                                            color: Colors.outlineVariant
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            Layout.leftMargin: 16
                                            text: "Key"
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Colors.backgroundText
                                            verticalAlignment: Text.AlignVCenter
                                        }

                                        Rectangle {
                                            Layout.preferredWidth: 1
                                            Layout.fillHeight: true
                                            color: Colors.outlineVariant
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            Layout.leftMargin: 16
                                            text: "Value"
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Colors.backgroundText
                                            verticalAlignment: Text.AlignVCenter
                                        }

                                        Rectangle {
                                            Layout.preferredWidth: 1
                                            Layout.fillHeight: true
                                            color: Colors.outlineVariant
                                        }

                                        Item {
                                            Layout.preferredWidth: 60
                                        }
                                    }
                                }

                                // Scrollable content
                                ScrollView {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true

                                    ColumnLayout {
                                        width: parent.width
                                        spacing: 0

                                        Repeater {
                                            model: queryModel

                                            Rectangle {
                                                Layout.fillWidth: true
                                                Layout.preferredHeight: 44
                                                color: index % 2 === 0 ? "transparent" : Colors.surfaceVariant

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 8
                                                    anchors.rightMargin: 8
                                                    spacing: 0

                                                    CheckBox {
                                                        Layout.preferredWidth: 40
                                                        Layout.alignment: Qt.AlignVCenter
                                                        checked: model.enabled !== undefined ? model.enabled : true
                                                        onCheckedChanged: {
                                                            queryModel.setData(queryModel.index(index, 0), checked, queryModel.EnabledRole)
                                                        }
                                                    }

                                                    Rectangle {
                                                        Layout.preferredWidth: 1
                                                        Layout.fillHeight: true
                                                        color: Colors.outlineVariant
                                                    }

                                                    TextField {
                                                        Layout.fillWidth: true
                                                        Layout.leftMargin: 8
                                                        Layout.rightMargin: 8
                                                        placeholderText: "Parameter key"
                                                        text: model.key || ""
                                                        font.pixelSize: 14
                                                        color: Colors.backgroundText
                                                        background: null
                                                        verticalAlignment: TextInput.AlignVCenter
                                                        selectByMouse: true
                                                        onTextChanged: {
                                                            if (queryModel && index >= 0) {
                                                                queryModel.setData(queryModel.index(index, 0), text, queryModel.KeyRole)
                                                            }
                                                        }
                                                    }

                                                    Rectangle {
                                                        Layout.preferredWidth: 1
                                                        Layout.fillHeight: true
                                                        color: Colors.outlineVariant
                                                    }

                                                    TextField {
                                                        Layout.fillWidth: true
                                                        Layout.leftMargin: 8
                                                        Layout.rightMargin: 8
                                                        placeholderText: "Parameter value"
                                                        text: model.value || ""
                                                        font.pixelSize: 14
                                                        color: Colors.backgroundText
                                                        background: null
                                                        verticalAlignment: TextInput.AlignVCenter
                                                        selectByMouse: true
                                                        onTextChanged: {
                                                            if (queryModel && index >= 0) {
                                                                queryModel.setData(queryModel.index(index, 0), text, queryModel.ValueRole)
                                                            }
                                                        }
                                                    }

                                                    Rectangle {
                                                        Layout.preferredWidth: 1
                                                        Layout.fillHeight: true
                                                        color: Colors.outlineVariant
                                                    }

                                                    Button {
                                                        Layout.preferredWidth: 60
                                                        Layout.preferredHeight: 32
                                                        text: "🗑️"
                                                        background: Rectangle {
                                                            color: parent.hovered ? Colors.errorContainer : "transparent"
                                                            radius: 4
                                                        }
                                                        contentItem: Text {
                                                            text: parent.text
                                                            font.pixelSize: 16
                                                            horizontalAlignment: Text.AlignHCenter
                                                            verticalAlignment: Text.AlignVCenter
                                                        }
                                                        onClicked: {
                                                            queryModel.removeQuery(index)
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        // Empty state
                                        Item {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 100
                                            visible: queryModel.rowCount() === 0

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
                    
                    AuthEditor { 
                        id: authEditor
                        model: requestManager.authModel 
                        clip: true
                    }
                }
            }

            // Websocket/Zeromq view
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Spacing.md
                visible: protocolCombo.currentIndex === 2 || protocolCombo.currentIndex === 3  // Websocket or zeromq
                
                // Messages header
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
                
                // Messages container
                SplitView {
                    orientation: Qt.Vertical
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    
                    // Messages list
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
                            
                            // Messages list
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
                                
                                // Track if we are at the bottom when user scrolls manually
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

                                // Empty state message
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

                    // Message input section
                    Rectangle {
                        SplitView.fillWidth: true
                        SplitView.preferredHeight: 120
                        SplitView.minimumHeight: 100
                        color: Colors.surfaceContainer
                        border.color: Colors.inputBorder
                        border.width: 1
                        radius: Spacing.radiusMd

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: Spacing.sm
                            enabled: requestManager.isConnected

                            SimpleAppTextField {
                                id: messageInput
                                Layout.fillWidth: true
                                label: "Message"
                                emoji: "💬"
                                placeholderText: "Enter your message here..."
                                visible: protocolCombo.currentIndex !== 1
                                multiline: false
                                // Single line for compact layout
                                onAccepted: sendButton.clicked()
                            }

                            SimpleAppButton {
                                id: sendButton
                                Layout.preferredWidth: 100
                                Layout.alignment: Qt.AlignBottom
                                text: "Send"
                                emoji: "📤"
                                variant: SimpleAppButton.Variant.Primary
                                visible: protocolCombo.currentIndex !== 1
                                enabled: messageInput.text.length > 0
                                onClicked: {
                                    if (protocolCombo.currentIndex === 2) {  // Websocket
                                        requestManager.sendWebSocketMessage(messageInput.text)
                                    } else if (protocolCombo.currentIndex === 3) {  // zeromq
                                        requestManager.executeZMQRequest(
                                            "SEND",
                                            urlField.text,
                                            zmqRoleCombo.currentText,
                                            messageInput.text
                                        )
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

    // Connect error handling
    Connections {
        target: requestManager
        function onErrorOccurred(error) {
            errorBanner.showError(error)
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import FlowDriver.UI 1.0
import "components"
import "theme"

Rectangle {
    id: root
    color: "#FFFFFF"
    
    required property RequestManager requestManager
    
    // Get theme from parent (main.qml)
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : null

    readonly property bool isWSorZMQ: {
        if (protocolCombo) {
            return protocolCombo.currentIndex === 2 || protocolCombo.currentIndex === 3  // WebSocket or ZeroMQ
        }
        return false
    }

    // Models
    BodyModel { id: bodyModel }
    QueryModel { id: queryModel }
    HeadersModel { id: headersModel }

    // ZeroMQ properties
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
            // Handle both Windows and Unix paths
            if (Qt.platform.os === "windows") {
                // Remove file:/// for Windows
                path = path.replace(/^(file:\/{3})/,"")
            } else {
                // For Unix, keep the leading slash
                path = path.replace(/^(file:\/{2})/,"")
            }
            requestManager.protoFilePath = path
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        spacing: 24
        
        // Error Banner
        ErrorBanner {
            id: errorBanner
            Layout.fillWidth: true
            autoHideDelay: 5000
            z: 1000
        }
        
        // Protocol Selection Row  
        RowLayout {
            id: protocolRow
            Layout.fillWidth: true
            spacing: 16
            
            // FORCE NO ROTATION
            rotation: 0
            
            Component.onCompleted: {
                console.log("ProtocolRow - x:", x, "y:", y, "rotation:", rotation)
                rotation = 0  // Force reset
            }
            
            onXChanged: console.log("ProtocolRow X changed to:", x)
            onYChanged: console.log("ProtocolRow Y changed to:", y)
            onRotationChanged: {
                console.log("ProtocolRow ROTATION changed to:", rotation, "FORCING BACK TO 0")
                rotation = 0  // Force back to 0
            }
            
            SimpleAppComboBox {
                id: protocolCombo
                Layout.preferredWidth: 200
                Layout.alignment: Qt.AlignBottom
                label: "Protocol"
                emoji: "🔗"
                model: ["🌐 REST", "⚡ gRPC", "🔌 WebSocket", "📡 ZeroMQ"]
                currentIndex: 0
                
                Component.onCompleted: {
                    console.log("ProtocolCombo - x:", x, "y:", y, "rotation:", rotation)
                }
                onXChanged: console.log("ProtocolCombo X changed to:", x)
                onYChanged: console.log("ProtocolCombo Y changed to:", y)
                onRotationChanged: console.log("ProtocolCombo ROTATION changed to:", rotation)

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
                Layout.alignment: Qt.AlignBottom
                visible: protocolCombo.currentIndex !== 1  // not gRPC
                label: "URL"
                emoji: "🌐"
                clearable: true
                placeholderText: {
                    switch(protocolCombo.currentIndex) {
                        case 2: return "ws://localhost:8080 or wss://example.com"  // WebSocket
                        case 3: return "tcp://127.0.0.1:5555"  // ZeroMQ
                        default: return "https://api.example.com"  // REST
                    }
                }
                
                Component.onCompleted: {
                    console.log("URLField - x:", x, "y:", y, "rotation:", rotation)
                }
                onXChanged: console.log("URLField X changed to:", x, "parent rotation:", parent.rotation)
                onYChanged: console.log("URLField Y changed to:", y, "parent rotation:", parent.rotation)
                onRotationChanged: console.log("URLField ROTATION changed to:", rotation)
                
                Timer {
                    interval: 1000
                    repeat: true
                    running: true
                    onTriggered: {
                        console.log("URLField position check - x:", urlField.x, "y:", urlField.y, "rotation:", urlField.rotation)
                        console.log("ProtocolRow rotation:", protocolRow.rotation)
                    }
                }
            }

            // Proto file selection for gRPC - moved to same row as protocol
            SimpleAppTextField {
                id: protoFileField
                Layout.fillWidth: true
                visible: protocolCombo.currentIndex === 1  // gRPC
                label: "Proto File"
                emoji: "📜"
                text: requestManager.protoFilePath
                readOnly: true
                placeholderText: "Select a .proto file..."
            }
            SimpleAppButton {
                Layout.preferredWidth: 120
                Layout.alignment: Qt.AlignBottom
                visible: protocolCombo.currentIndex === 1  // gRPC
                text: "Browse"
                emoji: "📁"
                variant: SimpleAppButton.Variant.Secondary
                onClicked: protoFileDialog.open()
            }

            // Connect/Send button - aligned to the bottom
            SimpleAppButton {
                Layout.preferredWidth: 140
                Layout.alignment: Qt.AlignBottom
                // Layout.topMargin: 10
                // implicitHeight: methodCombo.implicitHeight - 20
                // anchors.top: parent.top
                // anchors.bottom: parent.top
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
                visible: protocolCombo.currentIndex !== 1  // not gRPC
                enabled: !requestManager.isLoading && 
                         urlField.text.length > 0
                         
                onClicked: {
                    if (requestManager) {
                        if (requestManager.isConnected) {
                            requestManager.disconnect()
                            return
                        }

                        // Basic URL validation
                        if (urlField.text.length === 0) {
                            errorBanner.showError("Please enter a URL")
                            return
                        }

                        if (protocolCombo.currentIndex === 2) {  // WebSocket
                            requestManager.connectWebSocket(urlField.text)
                        } else if (protocolCombo.currentIndex === 3) {  // ZeroMQ
                            requestManager.connectZMQ(
                                urlField.text,
                                zmqPatternCombo.currentText,
                                zmqRoleCombo.currentText
                            )
                        } else if (protocolCombo.currentIndex === 1) {  // gRPC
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

        // ZeroMQ Pattern/Role selection (only visible for ZeroMQ)
        RowLayout {
            Layout.fillWidth: true
            spacing: 16
            visible: protocolCombo.currentIndex === 3  // ZeroMQ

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
                model: ["REQUESTER", "REPLIER"]  // Default for REQ-REP
            }

            Item { Layout.fillWidth: true }  // Spacer
        }

        // gRPC Controls - wrapped in ScrollView
        ScrollView {
            visible: protocolCombo.currentIndex === 1  // gRPC
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.maximumHeight: 600  // Limit height to prevent overflow
            clip: true
            
            ColumnLayout {
                width: parent.width
                spacing: 16


            // Endpoint Configuration
            RowLayout {
                Layout.fillWidth: true
                spacing: 16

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
                    Layout.alignment: Qt.AlignVCenter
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

            // gRPC Service and Method Selection
            RowLayout {
                Layout.fillWidth: true
                spacing: 16

                SimpleAppComboBox {
                    id: serviceCombo
                    Layout.fillWidth: true
                    label: "Service"
                    emoji: "🛠️"
                    model: requestManager.availableGrpcServices
                    enabled: model.length > 0
                    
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
                    onActivated: function(index) {
                        if (model[index]) {
                            requestManager.setGrpcMethod(model[index])
                        }
                    }
                }
            }

            // Method Stream Type Display and Controls
            RowLayout {
                Layout.fillWidth: true
                spacing: 16
                visible: serviceCombo.currentIndex >= 0 && grpcMethodCombo.currentIndex >= 0
                
                // Stream Type Display
                Rectangle {
                    Layout.preferredWidth: 200
                    Layout.preferredHeight: 44
                    color: "#F2F2F7"
                    border.color: "#E5E5EA"
                    border.width: 1
                    radius: 8
                    
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8
                        
                        Text {
                            text: "Stream Type:"
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: "#8E8E93"
                        }
                        
                        Text {
                            text: requestManager.currentMethodStreamType
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: "#000000"
                        }
                        
                        Item { Layout.fillWidth: true }
                    }
                }
                
                // gRPC Execute Button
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

            // Request Body Editor
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 8

                Text {
                    text: "📝 Request Body (JSON)"
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    color: "#000000"
                }
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 120
                    color: "#FFFFFF"
                    border.width: 1
                    border.color: grpcRequestBody.activeFocus ? "#34C759" : "#E5E5EA"
                    radius: 8
                    
                    ScrollView {
                        anchors.fill: parent
                        anchors.margins: 8
                        
                        TextArea {
                            id: grpcRequestBody
                            placeholderText: "Enter JSON request body..."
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

            // SSL Credentials (PEM) — optional
            ColumnLayout {
                Layout.fillWidth: true
                visible: sslCheckbox.checked
                spacing: 12
                
                Text {
                    text: "🔒 SSL/TLS Certificates"
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: "#000000"
                }
                
                // Root CA
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    
                    Text {
                        text: "Root CA (PEM):"
                        font.pixelSize: 12
                        color: "#8E8E93"
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 80
                        color: "#FFFFFF"
                        border.width: 1
                        border.color: rootCertPem.activeFocus ? "#34C759" : "#E5E5EA"
                        radius: 8
                        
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
                
                // Client Cert
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    
                    Text {
                        text: "Client Cert (PEM, optional):"
                        font.pixelSize: 12
                        color: "#8E8E93"
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 80
                        color: "#FFFFFF"
                        border.width: 1
                        border.color: clientCertPem.activeFocus ? "#34C759" : "#E5E5EA"
                        radius: 8
                        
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
                
                // Client Key
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    
                    Text {
                        text: "Client Key (PEM, optional):"
                        font.pixelSize: 12
                        color: "#8E8E93"
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 80
                        color: "#FFFFFF"
                        border.width: 1
                        border.color: clientKeyPem.activeFocus ? "#34C759" : "#E5E5EA"
                        radius: 8
                        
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
                    Layout.preferredWidth: 200
                    text: "Apply SSL Credentials"
                    emoji: "🔒"
                    variant: SimpleAppButton.Variant.Secondary
                    onClicked: requestManager.setGrpcSslPem(rootCertPem.text, clientCertPem.text, clientKeyPem.text)
                }
            }

                // Status Label
                Text {
                    text: {
                        if (!serviceCombo.model || !serviceCombo.model.length) return "⚠️ Please load a proto file first"
                        if (!grpcMethodCombo.model || !grpcMethodCombo.model.length) return "⚠️ Please select a service"
                        if (endpointField.text === "") return "⚠️ Please enter gRPC endpoint"
                        if (requestManager.grpcStreamingActive) return "🔄 Stream active"
                        return "✅ Ready for gRPC operations"
                    }
                    color: text.includes("⚠️") ? "#FF453A" : (text.includes("🔄") ? "#FF9F0A" : "#34C759")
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

            // REST View
            ColumnLayout {
                spacing: 16
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: protocolCombo.currentIndex === 0
                
                // Custom Tab Bar using SimpleAppButtons
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    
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
                        label: "Format"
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
                            // Check if there's a response to export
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

                // Hidden TabBar for state management
                TabBar {
                    id: tabBar
                    visible: false
                    currentIndex: 0
                }

                StackLayout {
                    currentIndex: tabBar.currentIndex
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    
                    // Custom Headers Editor
                    ColumnLayout {
                        spacing: 16
                        
                        RowLayout {
                            Layout.fillWidth: true
                            
                            Text {
                                text: "📋 Headers"
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                color: "#000000"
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
                        
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            color: "#FFFFFF"
                            border.color: "#E5E5EA"
                            border.width: 1
                            radius: 8
                            
                            ScrollView {
                                anchors.fill: parent
                                anchors.margins: 16
                                clip: true
                                
                                ColumnLayout {
                                    width: parent.width
                                    spacing: 12
                                    
                                    Repeater {
                                        model: headersModel
                                        
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 12
                                            
                                            SimpleAppTextField {
                                                Layout.fillWidth: true
                                                placeholderText: "Header name"
                                                text: model.name || ""
                                                onTextChanged: {
                                                    if (headersModel && index >= 0) {
                                                        headersModel.setData(headersModel.index(index, 0), text, headersModel.NameRole)
                                                    }
                                                }
                                            }
                                            
                                            SimpleAppTextField {
                                                Layout.fillWidth: true
                                                placeholderText: "Header value"
                                                text: model.value || ""
                                                onTextChanged: {
                                                    if (headersModel && index >= 0) {
                                                        headersModel.setData(headersModel.index(index, 0), text, headersModel.ValueRole)
                                                    }
                                                }
                                            }
                                            
                                            SimpleAppButton {
                                                Layout.preferredWidth: 44
                                                Layout.preferredHeight: 44
                                                text: "🗑️"
                                                variant: SimpleAppButton.Variant.Destructive
                                                onClicked: {
                                                    headersModel.remove(index)
                                                }
                                            }
                                        }
                                    }
                                    
                                    // Empty state
                                    Text {
                                        Layout.fillWidth: true
                                        text: "No headers added yet. Click 'Add Header' to get started."
                                        color: "#8E8E93"
                                        font.pixelSize: 14
                                        horizontalAlignment: Text.AlignHCenter
                                        visible: headersModel.rowCount() === 0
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
                    
                    // Custom Query Editor
                    ColumnLayout {
                        spacing: 16
                        
                        RowLayout {
                            Layout.fillWidth: true
                            
                            Text {
                                text: "🔍 Query Parameters"
                                font.pixelSize: 16
                                font.weight: Font.Medium
                                color: "#000000"
                            }
                            
                            Item { Layout.fillWidth: true }
                            
                            SimpleAppButton {
                                Layout.preferredWidth: 140
                                text: "Add Parameter"
                                emoji: "➕"
                                variant: SimpleAppButton.Variant.Secondary
                                onClicked: {
                                    queryModel.append("", "")
                                }
                            }
                        }
                        
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            color: "#FFFFFF"
                            border.color: "#E5E5EA"
                            border.width: 1
                            radius: 8
                            
                            ScrollView {
                                anchors.fill: parent
                                anchors.margins: 16
                                clip: true
                                
                                ColumnLayout {
                                    width: parent.width
                                    spacing: 12
                                    
                                    Repeater {
                                        model: queryModel
                                        
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 12
                                            
                                            SimpleAppTextField {
                                                Layout.fillWidth: true
                                                placeholderText: "Parameter name"
                                                text: model.name || ""
                                                onTextChanged: {
                                                    if (queryModel && index >= 0) {
                                                        queryModel.setData(queryModel.index(index, 0), text, queryModel.NameRole)
                                                    }
                                                }
                                            }
                                            
                                            SimpleAppTextField {
                                                Layout.fillWidth: true
                                                placeholderText: "Parameter value"
                                                text: model.value || ""
                                                onTextChanged: {
                                                    if (queryModel && index >= 0) {
                                                        queryModel.setData(queryModel.index(index, 0), text, queryModel.ValueRole)
                                                    }
                                                }
                                            }
                                            
                                            SimpleAppButton {
                                                Layout.preferredWidth: 44
                                                Layout.preferredHeight: 44
                                                text: "🗑️"
                                                variant: SimpleAppButton.Variant.Destructive
                                                onClicked: {
                                                    queryModel.remove(index)
                                                }
                                            }
                                        }
                                    }
                                    
                                    // Empty state
                                    Text {
                                        Layout.fillWidth: true
                                        text: "No query parameters added yet. Click 'Add Parameter' to get started."
                                        color: "#8E8E93"
                                        font.pixelSize: 14
                                        horizontalAlignment: Text.AlignHCenter
                                        visible: queryModel.rowCount() === 0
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

            // WebSocket/ZeroMQ View
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 16
                visible: protocolCombo.currentIndex === 2 || protocolCombo.currentIndex === 3  // WebSocket or ZeroMQ
                
                // Messages header - moved above messages container
                RowLayout {
                    Layout.fillWidth: true
                    
                    Text {
                        text: "💬 Messages (" + messagesModel.count + ")"
                        font.pixelSize: 16
                        font.weight: Font.Medium
                        color: "#000000"
                    }
                    
                    Item { Layout.fillWidth: true }
                    
                    SimpleAppButton {
                        Layout.preferredWidth: 80
                        text: "Clear"
                        emoji: "🗑️"
                        variant: SimpleAppButton.Variant.Secondary
                        onClicked: messagesModel.clear()
                    }
                }
                
                // Messages Container
                SplitView {
                    orientation: Qt.Vertical
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    
                    // Messages list - Clean, minimal design
                    Rectangle {
                        SplitView.fillWidth: true
                        SplitView.fillHeight: true
                        SplitView.minimumHeight: 150
                        color: "#FFFFFF"
                        border.color: "#E5E5EA"
                        border.width: 1
                        radius: 8

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 12
                            
                            // Messages list
                            ListView {
                                id: messagesListView
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                model: messagesModel
                                spacing: 8
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                ScrollBar.vertical: ScrollBar {}
                                
                                // Auto-scroll logic
                                onContentHeightChanged: {
                                    if (atYEnd || contentHeight <= height) {
                                        positionViewAtEnd();
                                    }
                                }
                                
                                // Track if we're at the bottom when user scrolls manually
                                property bool atYEnd: true
                                onMovementStarted: {
                                    atYEnd = contentY + height >= contentHeight;
                                }

                                delegate: Rectangle {
                                    width: messagesListView.width
                                    height: messageColumn.height + 16
                                    color: model.direction === "Sent" ? "#e8f5e9" : "#f3e5f5"
                                    radius: 8

                                    ColumnLayout {
                                        id: messageColumn
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.margins: 12
                                        spacing: 4

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8

                                            Text {
                                                text: model.direction
                                                font.bold: true
                                                font.pixelSize: 12
                                            }

                                            Text {
                                                text: model.timestamp
                                                font.pixelSize: 10
                                                color: "#666666"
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
                                    color: "#8E8E93"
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
                        color: "#F9F9F9"
                        border.color: "#E5E5EA"
                        border.width: 1
                        radius: 8

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 12
                            enabled: requestManager.isConnected

                            SimpleAppTextField {
                                id: messageInput
                                Layout.fillWidth: true
                                label: "Message"
                                emoji: "💬"
                                placeholderText: "Enter your message here..."
                                visible: protocolCombo.currentIndex !== 1
                                onAccepted: sendButton.clicked()
                            }

                            SimpleAppButton {
                                id: sendButton
                                Layout.preferredWidth: 100
                                Layout.alignment: Qt.AlignVCenter
                                text: "Send"
                                emoji: "📤"
                                variant: SimpleAppButton.Variant.Primary
                                visible: protocolCombo.currentIndex !== 1
                                enabled: messageInput.text.length > 0
                                onClicked: {
                                    if (protocolCombo.currentIndex === 2) {  // WebSocket
                                        requestManager.sendWebSocketMessage(messageInput.text)
                                    } else if (protocolCombo.currentIndex === 3) {  // ZeroMQ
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

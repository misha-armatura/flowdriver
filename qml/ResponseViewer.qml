import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "theme"

Rectangle {
    id: root
    color: Colors.background
    
    property ResponseModel responseModel
    property var requestManager: null
    
    // Response content processing
    readonly property string responseText: responseModel ? getFormattedResponse() : ""
    readonly property bool hasResponse: responseModel && responseModel.statusCode > 0
    readonly property bool hasError: responseModel && responseModel.error !== ""
    readonly property string contentType: getContentType()
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Spacing.md
        spacing: Spacing.md

        // Response status bar
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 60
            radius: Spacing.radiusSm
            color: Colors.surfaceVariant
            border.width: 1
            border.color: Colors.outlineVariant
            visible: hasResponse
            
            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: Spacing.md
                spacing: Spacing.md
                
                // Status code with color coding
                Rectangle {
                    Layout.preferredWidth: 60
                    Layout.preferredHeight: 24
                    Layout.alignment: Qt.AlignVCenter
                    radius: Spacing.radiusFull
                    color: getStatusColor()
                    
                    Text {
                        anchors.centerIn: parent
                        text: responseModel ? responseModel.statusCode.toString() : "0"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Colors.primaryText
                    }
                }
                
                // Status text
                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: getStatusText()
                    font.pixelSize: 14
                    color: Colors.surfaceText
                }
                
                Item { Layout.fillWidth: true }
                
                // Performance metrics
                RowLayout {
                    spacing: Spacing.lg
                    
                    // Response time
                    Column {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Spacing.xs
                        Text {
                            text: "Time"
                            font.pixelSize: 11
                            color: Colors.surfaceVariantText
                        }
                        Text {
                            text: responseModel ? responseModel.time.toString() : "0 ms"
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: getTimeColor()
                        }
                    }
                    
                    // Response size
                    Column {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Spacing.xs
                        Text {
                            text: "Size"
                            font.pixelSize: 11
                            color: Colors.surfaceVariantText
                        }
                        Text {
                            text: formatBytes(getResponseSize())
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: Colors.surfaceText
                        }
                    }
                    
                    // Content type
                    Column {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Spacing.xs
                        Text {
                            text: "Type"
                            font.pixelSize: 11
                            color: Colors.surfaceVariantText
                        }
                        Text {
                            text: contentType
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: Colors.surfaceText
                        }
                    }
                }
                
                // Export button
                SimpleAppButton {
                    Layout.preferredWidth: 100
                    Layout.alignment: Qt.AlignTop
                    text: "Export"
                    emoji: "📊"
                    variant: SimpleAppButton.Variant.Secondary
                    onClicked: exportMenu.open()
                    
                    Menu {
                        id: exportMenu
                        y: parent.height + Spacing.xs
                        
                        background: Rectangle {
                            color: Colors.surface
                            radius: Spacing.radiusSm
                            border.width: 1
                            border.color: Colors.outlineVariant
                            
                            Rectangle {
                                anchors.fill: parent
                                anchors.topMargin: 2
                                anchors.leftMargin: 1
                                radius: parent.radius
                                color: Colors.cardElevation
                                z: -1
                            }
                        }
                        
                        MenuItem {
                            text: "💾 Save as JSON"
                            font.pixelSize: 14
                            onTriggered: if(requestManager) requestManager.exportResponse("JSON")
                            
                            background: Rectangle {
                                color: parent.hovered ? Colors.surfaceVariant : "transparent"
                                radius: Spacing.radiusSm
                            }
                        }
                        MenuItem {
                            text: "🌐 Save as HTML"
                            font.pixelSize: 14
                            onTriggered: if(requestManager) requestManager.exportResponse("HTML")
                            
                            background: Rectangle {
                                color: parent.hovered ? Colors.surfaceVariant : "transparent"
                                radius: Spacing.radiusSm
                            }
                        }
                        MenuItem {
                            text: "📋 Copy to Clipboard"
                            font.pixelSize: 14
                            onTriggered: copyToClipboard()
                            
                            background: Rectangle {
                                color: parent.hovered ? Colors.surfaceVariant : "transparent"
                                radius: Spacing.radiusSm
                            }
                        }
                    }
                }
            }
        }
        
        // Response tabs
        TabBar {
            id: responseTabBar
            Layout.fillWidth: true
            visible: hasResponse

            background: Rectangle {
                color: Colors.surfaceVariant
                radius: Spacing.radiusSm
            }

            TabButton {
                text: "Response Body"
                font.pixelSize: 12
                font.weight: responseTabBar.currentIndex === 0 ? Font.Bold : Font.Normal

                background: Rectangle {
                    color: responseTabBar.currentIndex === 0 ? Colors.primary : "transparent"
                    radius: Spacing.radiusSm
                    border.width: responseTabBar.currentIndex === 0 ? 0 : 1
                    border.color: Colors.inputBorder
                }

                contentItem: Text {
                    text: parent.text
                    font: parent.font
                    color: responseTabBar.currentIndex === 0 ? Colors.primaryText : Colors.backgroundText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
            TabButton {
                text: `Headers (${getHeaderCount()})`
                font.pixelSize: 12
                font.weight: responseTabBar.currentIndex === 1 ? Font.Bold : Font.Normal

                background: Rectangle {
                    color: responseTabBar.currentIndex === 1 ? Colors.primary : "transparent"
                    radius: Spacing.radiusSm
                    border.width: responseTabBar.currentIndex === 1 ? 0 : 1
                    border.color: Colors.inputBorder
                }

                contentItem: Text {
                    text: parent.text
                    font: parent.font
                    color: responseTabBar.currentIndex === 1 ? Colors.primaryText : Colors.backgroundText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
            TabButton {
                text: "Raw"
                font.pixelSize: 12
                font.weight: responseTabBar.currentIndex === 2 ? Font.Bold : Font.Normal

                background: Rectangle {
                    color: responseTabBar.currentIndex === 2 ? Colors.primary : "transparent"
                    radius: Spacing.radiusSm
                    border.width: responseTabBar.currentIndex === 2 ? 0 : 1
                    border.color: Colors.inputBorder
                }

                contentItem: Text {
                    text: parent.text
                    font: parent.font
                    color: responseTabBar.currentIndex === 2 ? Colors.primaryText : Colors.backgroundText
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }

        // Response content
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: responseTabBar.currentIndex
            visible: hasResponse

            // Body tab with syntax highlighting
            ModernCard {
                elevation: Spacing.elevationLow
                
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: Spacing.sm
                    clip: true
                    
                    TextArea {
                        id: responseBodyArea
                        text: hasError ? `Error: ${responseModel.error}` : responseText
                        readOnly: true
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        font.family: "JetBrains Mono, Consolas, Monaco, monospace"
                        font.pixelSize: 13
                        color: hasError ? Colors.error : getTextColor()
                        background: null
                        
                        // Use PlainText for formatted JSON to preserve formatting
                        textFormat: Text.PlainText
                        
                        Component.onCompleted: {
                            if (responseModel && responseModel.body) {
                                text = responseText
                            }
                        }
                        
                        Connections {
                            target: responseModel
                            function onResponseChanged() {
                                // Reset scroll position safely
                                var scrollView = responseBodyArea.parent.parent
                                if (scrollView && scrollView.ScrollBar && scrollView.ScrollBar.vertical) {
                                    scrollView.ScrollBar.vertical.position = 0
                                }
                                
                                // Update text with formatted content
                                responseBodyArea.text = responseText
                                console.log("Response updated, formatted text length:", responseText.length)
                            }
                        }
                    }
                }
            }

            // Headers tab
            ModernCard {
                elevation: Spacing.elevationLow
                
                ListView {
                    anchors.fill: parent
                    anchors.margins: Spacing.sm
                    model: responseModel ? responseModel.headers : []
                    clip: true
                    
                    delegate: Rectangle {
                        width: parent ? parent.width : 0
                        height: Math.max(Spacing.listItemHeight, headerValueText.implicitHeight + Spacing.sm * 2)
                        color: index % 2 === 0 ? "transparent" : Colors.surfaceVariant
                        
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: Spacing.sm
                            spacing: Spacing.md
                            
                            Text {
                                Layout.preferredWidth: 200
                                Layout.minimumWidth: 150
                                Layout.alignment: Qt.AlignTop
                                text: modelData.name
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: Colors.primary
                                elide: Text.ElideRight
                                wrapMode: Text.NoWrap
                            }
                            
                            Text {
                                id: headerValueText
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignTop
                                text: modelData.value
                                font.pixelSize: 14
                                color: Colors.surfaceText
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }
            }
            
            // Raw tab
            ModernCard {
                elevation: Spacing.elevationLow
                
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: Spacing.sm
                    clip: true
                    
                    TextArea {
                        text: responseModel ? responseModel.body : ""
                        readOnly: true
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        font.family: "JetBrains Mono, Consolas, Monaco, monospace"
                        font.pixelSize: 12
                        color: Colors.surfaceText
                        background: null
                    }
                }
            }
        }
        
        // Empty state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !hasResponse
            
            Column {
                anchors.centerIn: parent
                spacing: Spacing.lg
                
                Text {
                    text: "📋"
                    font.pixelSize: 48
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                
                Text {
                    text: "No Response Yet"
                    font.pixelSize: 20
                    font.weight: Font.Medium
                    color: Colors.surfaceVariantText
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                
                Text {
                    text: "Send a request to see the response here"
                    font.pixelSize: 14
                    color: Colors.surfaceVariantText
                    anchors.horizontalCenter: parent.horizontalCenter
                }
            }
        }
    }
    
    // Utility functions
    function getContentType() {
        if (!responseModel || !responseModel.headers) return "Unknown"
        
        for (let header of responseModel.headers) {
            if (header.name.toLowerCase() === "content-type") {
                let type = header.value.toLowerCase()
                if (type.includes("json")) return "JSON"
                if (type.includes("xml")) return "XML"
                if (type.includes("html")) return "HTML"
                if (type.includes("text")) return "Text"
                return "Binary"
            }
        }
        return "Unknown"
    }
    
    function getStatusColor() {
        if (!responseModel) return Colors.outline
        return Colors.getStatusColor(responseModel.statusCode)
    }
    
    function getStatusText() {
        if (!responseModel) return "No Response"
        
        const code = responseModel.statusCode
        if (code >= 200 && code < 300) return "Success"
        if (code >= 300 && code < 400) return "Redirect"
        if (code >= 400 && code < 500) return "Client Error"
        if (code >= 500) return "Server Error"
        return "Unknown"
    }
    
    function getTimeColor() {
        if (!responseModel) return Colors.surfaceText
        
        const time = responseModel.time
        if (time < 100) return Colors.success
        if (time < 500) return Colors.warning
        return Colors.error
    }
    
    function getResponseSize() {
        if (!responseModel) return 0
        // Approximate size by UTF-16 length * 2 (not exact for UTF-8), avoids TextEncoder
        return responseText ? responseText.length * 2 : 0
    }
    
    function formatBytes(bytes) {
        if (bytes === 0) return "0 B"
        const k = 1024
        const sizes = ["B", "KB", "MB", "GB"]
        const i = Math.floor(Math.log(bytes) / Math.log(k))
        return parseFloat((bytes / Math.pow(k, i)).toFixed(1)) + " " + sizes[i]
    }
    
    function getHeaderCount() {
        return responseModel && responseModel.headers ? responseModel.headers.length : 0
    }
    
    function getTextColor() {
        if (contentType === "JSON") return Colors.surfaceText
        if (contentType === "XML") return Colors.surfaceText
        return Colors.surfaceText
    }
    
    function highlightJson(jsonText) {
        if (!jsonText || jsonText.length === 0) return ""
        
        try {
            // Simple json syntax highlighting
            let highlighted = jsonText
                .replace(/"([^"]+)":/g, `<span style="color: ${Colors.primary};">"$1":</span>`)
                .replace(/:\s*"([^"]*)"/g, ': <span style="color: ${Colors.success};">"$1"</span>')
                .replace(/:\s*(\d+\.?\d*)/g, ': <span style="color: ${Colors.warning};">$1</span>')
                .replace(/:\s*(true|false|null)/g, ': <span style="color: ${Colors.info};">$1</span>')
            
            return highlighted
        } catch (e) {
            return jsonText
        }
    }
    
    function getFormattedResponse() {
        if (!responseModel || !responseModel.body) return ""
        
        try {
            if (contentType === "JSON") {
                // Try to parse and format JSON with proper indentation
                const parsed = JSON.parse(responseModel.body)
                return JSON.stringify(parsed, null, 4)
            }
        } catch (e) {
            console.log("JSON parse error:", e)
            // If parsing fails, return original
        }
        
        return responseModel.body
    }
    
    function copyToClipboard() {
        if (responseModel) {
            // TODO: Implement clipboard functionality
            console.log("Copy to clipboard requested")
        }
    }
} 

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "theme" as ThemePkg

Rectangle {
    id: root
    color: theme.colors.background
    
    // Get theme from parent or fallback to Theme singleton
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : ThemePkg.Theme
    property ResponseModel responseModel
    property var requestManager: null
    
    // Response content processing
    readonly property string responseText: responseModel ? getFormattedResponse() : ""
    readonly property bool hasResponse: responseModel && responseModel.statusCode > 0
    readonly property bool hasError: responseModel && responseModel.error !== ""
    readonly property string contentType: getContentType()
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: theme.spacing.md
        spacing: theme.spacing.md

        // Response status bar
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 60
            radius: theme.spacing.radiusSm
            color: theme.colors.surfaceVariant
            border.width: 1
            border.color: theme.colors.outlineVariant
            visible: hasResponse
            
            RowLayout {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: theme.spacing.md
                spacing: theme.spacing.md
                
                // Status code with color coding
                Rectangle {
                    Layout.preferredWidth: 60
                    Layout.preferredHeight: 24
                    Layout.alignment: Qt.AlignVCenter
                    radius: theme.spacing.radiusFull
                    color: getStatusColor()
                    
                    Text {
                        anchors.centerIn: parent
                        text: responseModel ? responseModel.statusCode.toString() : "0"
                        font.family: theme.typography.labelMedium.family
                        font.pixelSize: theme.typography.labelMedium.pixelSize
                        font.weight: Font.Bold
                        color: theme.colors.primaryText
                    }
                }
                
                // Status text
                Text {
                    Layout.alignment: Qt.AlignVCenter
                    text: getStatusText()
                    font: theme.typography.bodyMedium
                    color: theme.colors.surfaceText
                }
                
                Item { Layout.fillWidth: true }
                
                // Performance metrics
                RowLayout {
                    spacing: theme.spacing.lg
                    
                    // Response time
                    Column {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2
                        Text {
                            text: "Time"
                            font: theme.typography.labelSmall
                            color: theme.colors.surfaceVariantText
                        }
                        Text {
                            text: responseModel ? responseModel.time.toString() : "0 ms"
                            font.family: theme.typography.bodyMedium.family
                            font.pixelSize: theme.typography.bodyMedium.pixelSize
                            font.weight: Font.Medium
                            color: getTimeColor()
                        }
                    }
                    
                    // Response size
                    Column {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2
                        Text {
                            text: "Size"
                            font: theme.typography.labelSmall
                            color: theme.colors.surfaceVariantText
                        }
                        Text {
                            text: formatBytes(getResponseSize())
                            font.family: theme.typography.bodyMedium.family
                            font.pixelSize: theme.typography.bodyMedium.pixelSize
                            font.weight: Font.Medium
                            color: theme.colors.surfaceText
                        }
                    }
                    
                    // Content type
                    Column {
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2
                        Text {
                            text: "Type"
                            font: theme.typography.labelSmall
                            color: theme.colors.surfaceVariantText
                        }
                        Text {
                            text: contentType
                            font.family: theme.typography.bodyMedium.family
                            font.pixelSize: theme.typography.bodyMedium.pixelSize
                            font.weight: Font.Medium
                            color: theme.colors.surfaceText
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
                        y: parent.height + 4
                        
                        background: Rectangle {
                            color: theme.colors.surface
                            radius: theme.spacing.radiusSm
                            border.width: 1
                            border.color: theme.colors.outlineVariant
                            
                            Rectangle {
                                anchors.fill: parent
                                anchors.topMargin: 2
                                anchors.leftMargin: 1
                                radius: parent.radius
                                color: "#20000000"
                                z: -1
                            }
                        }
                        
                        MenuItem {
                            text: "💾 Save as JSON"
                            font: theme.typography.bodyMedium
                            onTriggered: if(requestManager) requestManager.exportResponse("JSON")
                            
                            background: Rectangle {
                                color: parent.hovered ? theme.colors.surfaceVariant : "transparent"
                                radius: theme.spacing.radiusSm
                            }
                        }
                        MenuItem {
                            text: "🌐 Save as HTML"
                            font: theme.typography.bodyMedium
                            onTriggered: if(requestManager) requestManager.exportResponse("HTML")
                            
                            background: Rectangle {
                                color: parent.hovered ? theme.colors.surfaceVariant : "transparent"
                                radius: theme.spacing.radiusSm
                            }
                        }
                        MenuItem {
                            text: "📋 Copy to Clipboard"
                            font: theme.typography.bodyMedium
                            onTriggered: copyToClipboard()
                            
                            background: Rectangle {
                                color: parent.hovered ? theme.colors.surfaceVariant : "transparent"
                                radius: theme.spacing.radiusSm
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
            
            TabButton { 
                text: "Response Body"
                font: theme.typography.labelMedium
            }
            TabButton { 
                text: `Headers (${getHeaderCount()})`
                font: theme.typography.labelMedium
            }
            TabButton { 
                text: "Raw"
                font: theme.typography.labelMedium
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
                elevation: theme.spacing.elevationLow
                
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: theme.spacing.sm
                    clip: true
                    
                    TextArea {
                        id: responseBodyArea
                        text: hasError ? `Error: ${responseModel.error}` : responseText
                        readOnly: true
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        font.family: "JetBrains Mono, Consolas, Monaco, monospace"
                        font.pixelSize: 13
                        color: hasError ? theme.colors.error : getTextColor()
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
                elevation: theme.spacing.elevationLow
                
                ListView {
                    anchors.fill: parent
                    anchors.margins: theme.spacing.sm
                    model: responseModel ? responseModel.headers : []
                    clip: true
                    
                    delegate: Rectangle {
                        width: parent ? parent.width : 0
                        height: Math.max(theme.spacing.listItemHeight, headerValueText.implicitHeight + theme.spacing.sm * 2)
                        color: index % 2 === 0 ? "transparent" : theme.colors.surfaceVariant
                        
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: theme.spacing.sm
                            spacing: theme.spacing.md
                            
                            Text {
                                Layout.preferredWidth: 200
                                Layout.minimumWidth: 150
                                Layout.alignment: Qt.AlignTop
                                text: modelData.name
                                font.family: theme.typography.bodyMedium.family
                                font.pixelSize: theme.typography.bodyMedium.pixelSize
                                font.weight: Font.Medium
                                color: theme.colors.primary
                                elide: Text.ElideRight
                                wrapMode: Text.NoWrap
                            }
                            
                            Text {
                                id: headerValueText
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignTop
                                text: modelData.value
                                font: theme.typography.bodyMedium
                                color: theme.colors.surfaceText
                                wrapMode: Text.Wrap
                            }
                        }
                    }
                }
            }
            
            // Raw tab
            ModernCard {
                elevation: theme.spacing.elevationLow
                
                ScrollView {
                    anchors.fill: parent
                    anchors.margins: theme.spacing.sm
                    clip: true
                    
                    TextArea {
                        text: responseModel ? responseModel.body : ""
                        readOnly: true
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        font.family: "JetBrains Mono, Consolas, Monaco, monospace"
                        font.pixelSize: 12
                        color: theme.colors.surfaceText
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
                spacing: theme.spacing.lg
                
                Text {
                    text: "📋"
                    font.pixelSize: 48
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                
                Text {
                    text: "No Response Yet"
                    font: theme.typography.headlineSmall
                    color: theme.colors.surfaceVariantText
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                
                Text {
                    text: "Send a request to see the response here"
                    font: theme.typography.bodyMedium
                    color: theme.colors.surfaceVariantText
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
        if (!responseModel) return theme.colors.outline
        return theme.colors.getStatusColor(responseModel.statusCode)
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
        if (!responseModel) return theme.colors.surfaceText
        
        const time = responseModel.time
        if (time < 100) return theme.colors.success
        if (time < 500) return theme.colors.warning
        return theme.colors.error
    }
    
    function getResponseSize() {
        if (!responseModel) return 0
        // fallback: approximate size by UTF-16 length * 2 (not exact for UTF-8), avoids TextEncoder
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
        if (contentType === "JSON") return theme.colors.surfaceText
        if (contentType === "XML") return theme.colors.surfaceText
        return theme.colors.surfaceText
    }
    
    function highlightJson(jsonText) {
        if (!jsonText || jsonText.length === 0) return ""
        
        try {
            // Simple JSON syntax highlighting
            let highlighted = jsonText
                .replace(/"([^"]+)":/g, `<span style="color: ${theme.colors.primary};">"$1":</span>`)
                .replace(/:\s*"([^"]*)"/g, ': <span style="color: ${theme.colors.success};">"$1"</span>')
                .replace(/:\s*(\d+\.?\d*)/g, ': <span style="color: ${theme.colors.warning};">$1</span>')
                .replace(/:\s*(true|false|null)/g, ': <span style="color: ${theme.colors.info};">$1</span>')
            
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
                return JSON.stringify(parsed, null, 4)  // 4 spaces for better readability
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

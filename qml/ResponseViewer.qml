import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0

Rectangle {
    id: root
    color: theme.colors.background
    
    // Get theme from parent
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : null
    property ResponseModel responseModel
    property var requestManager: null
    
    // Response content processing
    readonly property string responseText: responseModel ? responseModel.formattedBody : ""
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
            Layout.preferredHeight: theme.spacing.listItemHeight
            radius: theme.spacing.radiusSm
            color: theme.colors.surfaceVariant
            border.width: 1
            border.color: theme.colors.outlineVariant
            visible: hasResponse
            
            RowLayout {
                anchors.fill: parent
                anchors.margins: theme.spacing.sm
                spacing: theme.spacing.md
                
                // Status code with color coding
                Rectangle {
                    Layout.preferredWidth: 60
                    Layout.preferredHeight: 24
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
                        spacing: 2
                        Text {
                            text: "Time"
                            font: theme.typography.labelSmall
                            color: theme.colors.surfaceVariantText
                        }
                        Text {
                            text: (responseModel ? responseModel.time : "0") + " ms"
                            font.family: theme.typography.bodyMedium.family
                            font.pixelSize: theme.typography.bodyMedium.pixelSize
                            font.weight: Font.Medium
                            color: getTimeColor()
                        }
                    }
                    
                    // Response size
                    Column {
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
                ModernButton {
                    text: "Export"
                    variant: ModernButton.Variant.Outline
                    size: ModernButton.Size.Small
                    onClicked: exportMenu.open()
                    
                    Menu {
                        id: exportMenu
                        y: parent.height
                        
                        MenuItem {
                            text: "Save as JSON"
                            onTriggered: if(requestManager) requestManager.exportResponse("JSON")
                        }
                        MenuItem {
                            text: "Save as HTML"
                            onTriggered: if(requestManager) requestManager.exportResponse("HTML")
                        }
                        MenuItem {
                            text: "Copy to Clipboard"
                            onTriggered: copyToClipboard()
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
                        
                        // Simple syntax highlighting for JSON
                        textFormat: Text.RichText
                        
                        Component.onCompleted: {
                            if (!hasError && contentType === "JSON") {
                                text = highlightJson(responseText)
                            }
                        }
                        
                        Connections {
                            target: responseModel
                            function onFormattedBodyChanged() {
                                if (!hasError && contentType === "JSON") {
                                    responseBodyArea.text = highlightJson(responseText)
                                } else {
                                    responseBodyArea.text = responseText
                                }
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
                        width: parent.width
                        height: theme.spacing.listItemHeight
                        color: index % 2 === 0 ? "transparent" : theme.colors.surfaceVariant
                        
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: theme.spacing.sm
                            spacing: theme.spacing.md
                            
                            Text {
                                Layout.preferredWidth: 200
                                text: modelData.name
                                font.family: theme.typography.bodyMedium.family
                                font.pixelSize: theme.typography.bodyMedium.pixelSize
                                font.weight: Font.Medium
                                color: theme.colors.primary
                                elide: Text.ElideRight
                            }
                            
                            Text {
                                Layout.fillWidth: true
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
                        text: responseModel ? responseModel.rawResponse : ""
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
    
    function copyToClipboard() {
        if (responseModel) {
            // TODO: Implement clipboard functionality
            console.log("Copy to clipboard requested")
        }
    }
} 

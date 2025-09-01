import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import FlowDriver.UI 1.0
import "components" as Components
import "components"
import "views" as Views

ApplicationWindow {
    id: mainWindow
    visible: true
    width: 1200
    height: 800
    title: "FlowDriver"
    minimumWidth: 800
    minimumHeight: 600
    // Modern Apple HIG inspired theme
    property QtObject theme: QtObject {
        property QtObject colors: QtObject {
            // Primary Brand Colors - Green Apple Style
            property color primary: "#34C759"          // Apple Green
            property color primaryVariant: "#30D158"   // Light Green
            property color secondary: "#00C7BE"        // Teal
            property color secondaryVariant: "#64D2FF" // Light Blue
            
            // Surface Colors - Clean White Theme
            property color background: "#FFFFFF"       // Pure White
            property color surface: "#FFFFFF"          // Pure White
            property color surfaceVariant: "#F2F2F7"   // iOS Gray 6
            property color surfaceContainer: "#F9F9F9" // Very Light Gray
            
            // Content Colors
            property color primaryText: "#FFFFFF"      // White on green
            property color secondaryText: "#000000"    // Black text
            property color backgroundText: "#000000"   // Black on white
            property color surfaceText: "#000000"      // Black text
            property color surfaceVariantText: "#8E8E93" // iOS Gray 3
            // State Colors - Apple System Colors
            property color error: "#FF453A"           // Apple Red
            property color errorContainer: "#FFE5E5"  // Light Red Background
            property color errorText: "#FFFFFF"       // White on red
            property color errorContainerText: "#FF453A" // Red text on light background
            
            property color warning: "#FF9F0A"         // Apple Orange
            property color warningContainer: "#FFF4E5" // Light Orange Background
            property color warningText: "#FFFFFF"     // White on orange
            property color warningContainerText: "#FF9F0A" // Orange text
            
            property color success: "#34C759"         // Apple Green (same as primary)
            property color successContainer: "#E8F8EA" // Light Green Background
            property color successText: "#FFFFFF"     // White on green
            property color successContainerText: "#34C759" // Green text
            
            property color info: "#007AFF"            // Apple Blue
            property color infoContainer: "#E5F1FF"   // Light Blue Background
            property color infoText: "#FFFFFF"        // White on blue
            property color infoContainerText: "#007AFF" // Blue text
            
            // Border & Outline Colors - Apple Style
            property color outline: "#C7C7CC"          // iOS Separator
            property color outlineVariant: "#E5E5EA"   // iOS Gray 5
            
            // Component Specific Colors
            property color inputBackground: "#FFFFFF"  // Pure white inputs
            property color inputBorder: "#E5E5EA"      // Light gray border
            property color inputBorderFocused: "#34C759" // Green focus
            property color inputText: "#000000"        // Black text
            property color inputPlaceholder: "#8E8E93" // Gray placeholder
            
            property color buttonPrimary: "#34C759"    // Green primary button
            property color buttonSecondary: "#F2F2F7"  // Light gray secondary
            property color buttonOutline: "transparent"
            property color buttonText: "#000000"       // Black text for secondary
            
            property color cardBackground: "#FFFFFF"   // Pure white cards
            property color cardElevation: "#00000008"  // Subtle shadow
            
            // Protocol Status Colors - Apple Inspired
            property color restColor: "#34C759"        // Green
            property color grpcColor: "#007AFF"        // Blue
            property color websocketColor: "#FF9F0A"   // Orange
            property color zeromqColor: "#AF52DE"      // Purple
            
            // HTTP Status Colors - Apple System Colors
            property color http1xx: "#007AFF"          // Blue for informational
            property color http2xx: "#34C759"          // Green for success
            property color http3xx: "#FF9F0A"          // Orange for redirection
            property color http4xx: "#FF453A"          // Red for client error
            property color http5xx: "#FF453A"          // Red for server error
            
            // Status color helper function
            function getStatusColor(statusCode) {
                if (statusCode >= 100 && statusCode < 200) return http1xx
                if (statusCode >= 200 && statusCode < 300) return http2xx
                if (statusCode >= 300 && statusCode < 400) return http3xx
                if (statusCode >= 400 && statusCode < 500) return http4xx
                if (statusCode >= 500) return http5xx
                return outline
            }
        }
        property QtObject typography: QtObject {
            property font headlineSmall: Qt.font({ family: "Inter", pixelSize: 24, weight: Font.Medium })
            property font labelMedium: Qt.font({ family: "Inter", pixelSize: 12, weight: Font.Medium })
            property font labelSmall: Qt.font({ family: "Inter", pixelSize: 11, weight: Font.Medium })
            property font bodySmall: Qt.font({ family: "Inter", pixelSize: 12, weight: Font.Normal })
            property font bodyMedium: Qt.font({ family: "Inter", pixelSize: 14, weight: Font.Normal })
            property font bodyLarge: Qt.font({ family: "Inter", pixelSize: 16, weight: Font.Normal })
        }
        property QtObject spacing: QtObject {
            property int unit: 8
            property int sm: 8
            property int md: 16
            property int lg: 24
            property int headerHeight: 64
            property int footerHeight: 48
            property int listItemHeight: 44
            property int elevationLow: 1
            property int zIndexRaised: 10
            property int zIndexNotification: 1300
            property int zIndexModal: 2000
            property int animationMedium: 200
            property int radiusSm: 6
            property int radiusLg: 12
            property int radiusFull: 100
        }
    }
    
    // Main layout
    ColumnLayout {
        anchors.fill: parent
        anchors.bottomMargin: theme.spacing.footerHeight
        spacing: 0
        
        // Header removed (selection is in RequestBuilder)
        
        // Main content area with improved layout and animations
        SplitView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            orientation: Qt.Vertical
            
            // Smooth transitions when protocol changes
            Behavior on opacity {
                NumberAnimation { duration: theme.spacing.animationMedium; easing.type: Easing.OutCubic }
            }
            
            // Request builder section
            Components.ModernCard {
                theme: mainWindow.theme
                SplitView.fillWidth: true
                SplitView.preferredHeight: parent.height * 0.6
                SplitView.minimumHeight: 400
                SplitView.minimumWidth: 400  // Add minimum width to prevent negative width
                elevation: theme.spacing.elevationLow
                
                RequestBuilder {
                    id: requestBuilder
                    anchors.fill: parent
                    anchors.margins: 8 // Smaller margins to fix negative width
                    requestManager: requestManager
                    theme: mainWindow.theme
                }
            }
            
            // Response section (only for REST)
            Components.ModernCard {
                theme: mainWindow.theme
                SplitView.fillWidth: true
                SplitView.fillHeight: true
                SplitView.minimumHeight: 200
                visible: requestManager.currentProtocol === "REST"
                elevation: theme.spacing.elevationLow
                
                ResponseViewer {
                    id: responseViewer
                    anchors.fill: parent
                    anchors.margins: 0
                    responseModel: responseModel
                    requestManager: requestManager
                    theme: mainWindow.theme
                }
            }
        }
    }
    
    // Loading overlay for the entire application
    LoadingOverlay {
        id: appLoadingOverlay
        anchors.fill: parent
        size: LoadingOverlay.Size.Medium
        isVisible: requestManager.isLoading
        message: {
            if (requestManager.isLoading) {
                switch(requestManager.currentProtocol) {
                    case "REST": return "📡 Sending REST request..."
                    case "WebSocket": return "🔌 Connecting to WebSocket..."
                    case "ZeroMQ": return "📡 Connecting to ZeroMQ..."
                    case "gRPC": return "⚡ Executing gRPC request..."
                    default: return "📤 Processing request..."
                }
            }
            return "Loading..."
        }
        blocking: requestManager.isLoading
    }
    
    // Error banner for application-wide error notifications
    ErrorBanner {
        id: appErrorBanner
        anchors {
            top: parent.top
            topMargin: theme.spacing.sm
            left: parent.left
            right: parent.right
            margins: theme.spacing.md
        }
        z: theme.spacing.zIndexNotification
        autoHideDelay: 4000 // Auto-hide faster to avoid overlap
    }
    
    // Models for data binding
    RequestManager {
        id: requestManager
        authModel: authModel
        
        onResponseReceived: function(result) {
            responseModel.updateResponse(result)
        }
        
        onErrorOccurred: function(error) {
            appErrorBanner.showError(error)
            console.error("Request error:", error)
        }
        
        Component.onCompleted: {
            console.log("RequestManager initialized")
        }
    }
    
    BodyModel {
        id: bodyModel
    }
    
    HeadersModel {
        id: headersModel
    }
    
    AuthModel {
        id: authModel
    }
    
    ResponseModel {
        id: responseModel
    }
    
    QueryModel {
        id: queryModel
    }
    
    // Export dialog
    ExportDialog {
        id: exportDialog
        
        onExportSaved: function(filePath, format, responseData) {
            requestManager.saveResponseToFile(filePath, format, responseData)
        }
    }
    
    Connections {
        target: requestManager
        function onExportRequested(format, response) {
            exportDialog.openForFormat(format, response)
        }
    }
    
    // Status bar - Fixed positioning to not overlap content
    Rectangle {
        id: statusBar
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: theme.spacing.footerHeight
        color: theme.colors.surfaceVariant
        border.width: 1
        border.color: theme.colors.outlineVariant
        z: theme.spacing.zIndexRaised // Ensure it stays on top
        
        RowLayout {
            anchors.fill: parent
            anchors.margins: theme.spacing.sm
            
            Text {
                text: "Ready"
                font: theme.typography.bodySmall
                color: theme.colors.surfaceVariantText
            }
            
            Item { Layout.fillWidth: true }
            
            Text {
                text: Qt.application.version && Qt.application.version.length > 0 ? `v${Qt.application.version}` : ""
                font: theme.typography.bodySmall
                color: theme.colors.surfaceVariantText
            }
        }
    }
} 

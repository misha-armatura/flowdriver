import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import FlowDriver.UI 1.0
import "components" as Components
import "theme" as Theme
import "views" as Views

ApplicationWindow {
    id: mainWindow
    visible: true
    width: 1200
    height: 800
    title: "FlowDriver"
    minimumWidth: 800
    minimumHeight: 600
    
    // Models
    WorkspaceModel {
        id: workspaceModel
    }
    
    // Theme system - Create inline theme object
    property QtObject theme: QtObject {
        property QtObject colors: QtObject {
            property color primary: "#6200EA"
            property color primaryVariant: "#3700B3"
            property color secondary: "#03DAC6"
            property color secondaryVariant: "#018786"
            
            property color background: "#FFFFFF"
            property color surface: "#FFFFFF" 
            property color surfaceVariant: "#F5F5F5"
            property color surfaceContainer: "#FAFAFA"
            
            property color primaryText: "#FFFFFF"
            property color secondaryText: "#000000"
            property color backgroundText: "#1C1B1F"
            property color surfaceText: "#1C1B1F"
            property color surfaceVariantText: "#49454F"
            
            property color error: "#B3261E"
            property color errorContainer: "#F9DEDC"
            property color errorText: "#FFFFFF"
            property color errorContainerText: "#410E0B"
            property color errorContainerOn: "#410E0B"
            
            property color warning: "#F57C00"
            property color warningContainer: "#FFF3E0"
            property color warningText: "#FFFFFF"
            property color warningContainerText: "#E65100"
            
            property color success: "#2E7D32"
            property color successContainer: "#E8F5E8"
            property color successText: "#FFFFFF"
            property color successContainerText: "#1B5E20"
            
            property color info: "#1976D2"
            property color infoContainer: "#E3F2FD"
            property color infoText: "#FFFFFF"
            property color infoContainerText: "#0D47A1"
            
            property color outline: "#79747E"
            property color outlineVariant: "#CAC4D0"
            
            property color inputBackground: "#F8F9FA"
            property color inputBorder: "#E0E0E0"
            property color inputBorderFocused: "#6200EA"
            property color inputText: "#1C1B1F"
            property color inputPlaceholder: "#757575"
            
            property color buttonPrimary: "#6200EA"
            property color buttonSecondary: "#E8DEF8"
            property color buttonOutline: "transparent"
            property color buttonText: "#1C1B1F"
            
            property color cardBackground: "#FFFFFF"
            property color cardElevation: "#0000001A"
            
            property color primaryContainer: "#EADDFF"
            
            property color restColor: "#4CAF50"
            property color grpcColor: "#2196F3"
            property color websocketColor: "#FF9800"
            property color zeromqColor: "#9C27B0"
            
            property color http1xx: "#1976D2"
            property color http2xx: "#2E7D32"
            property color http3xx: "#F57C00"
            property color http4xx: "#B3261E"
            property color http5xx: "#D32F2F"
            
            function getStatusColor(statusCode) {
                if (statusCode >= 100 && statusCode < 200) return http1xx
                if (statusCode >= 200 && statusCode < 300) return http2xx
                if (statusCode >= 300 && statusCode < 400) return http3xx
                if (statusCode >= 400 && statusCode < 500) return http4xx
                if (statusCode >= 500) return http5xx
                return outline
            }
            
            function getProtocolColor(protocol) {
                var p = protocol.toLowerCase()
                if (p === "rest") return restColor
                if (p === "grpc") return grpcColor
                if (p === "websocket") return websocketColor
                if (p === "zeromq") return zeromqColor
                return primary
            }
        }
        
        property QtObject typography: QtObject {
            property font displayLarge: Qt.font({ family: "Inter", pixelSize: 57, weight: Font.Normal })
            property font displayMedium: Qt.font({ family: "Inter", pixelSize: 45, weight: Font.Normal })
            property font displaySmall: Qt.font({ family: "Inter", pixelSize: 36, weight: Font.Normal })
            
            property font headlineLarge: Qt.font({ family: "Inter", pixelSize: 32, weight: Font.Medium })
            property font headlineMedium: Qt.font({ family: "Inter", pixelSize: 28, weight: Font.Medium })
            property font headlineSmall: Qt.font({ family: "Inter", pixelSize: 24, weight: Font.Medium })
            
            property font titleLarge: Qt.font({ family: "Inter", pixelSize: 22, weight: Font.Medium })
            property font titleMedium: Qt.font({ family: "Inter", pixelSize: 16, weight: Font.Medium })
            property font titleSmall: Qt.font({ family: "Inter", pixelSize: 14, weight: Font.Medium })
            
            property font labelLarge: Qt.font({ family: "Inter", pixelSize: 14, weight: Font.Medium })
            property font labelMedium: Qt.font({ family: "Inter", pixelSize: 12, weight: Font.Medium })
            property font labelSmall: Qt.font({ family: "Inter", pixelSize: 11, weight: Font.Medium })
            
            property font bodyLarge: Qt.font({ family: "Inter", pixelSize: 16, weight: Font.Normal })
            property font bodyMedium: Qt.font({ family: "Inter", pixelSize: 14, weight: Font.Normal })
            property font bodySmall: Qt.font({ family: "Inter", pixelSize: 12, weight: Font.Normal })
        }
        
        property QtObject spacing: QtObject {
            property int unit: 8
            
            property int xs: 4
            property int sm: 8
            property int md: 16
            property int lg: 24
            property int xl: 32
            property int xxl: 48
            property int xxxl: 64
            
            property int componentPadding: 16
            property int sectionSpacing: 24
            property int pageMargin: 32
            
            property int buttonPadding: 16
            property int buttonSpacing: 8
            property int buttonHeight: 40
            property int buttonHeightSmall: 32
            property int buttonHeightLarge: 48
            
            property int inputPadding: 16
            property int inputSpacing: 8
            property int inputHeight: 40
            property int inputHeightSmall: 32
            property int inputHeightLarge: 48
            
            property int cardPadding: 16
            property int cardMargin: 8
            property int cardSpacing: 24
            
            property int radiusXs: 2
            property int radiusSm: 4
            property int radiusMd: 8
            property int radiusLg: 12
            property int radiusXl: 16
            property int radiusXxl: 24
            property int radiusFull: 999
            
            property int iconXs: 12
            property int iconSm: 16
            property int iconMd: 24
            property int iconLg: 32
            property int iconXl: 40
            property int iconXxl: 48
            
            property int toolbarHeight: 56
            property int sidebarWidth: 280
            property int sidebarWidthCollapsed: 60
            property int headerHeight: 64
            property int footerHeight: 48
            
            property int contentMaxWidth: 1200
            property int contentMargin: 32
            property int contentPadding: 24
            
            property int listItemHeight: 48
            property int listItemPadding: 16
            property int tableRowHeight: 40
            property int tableHeaderHeight: 48
            property int tableCellPadding: 8
            
            property int modalPadding: 32
            property int modalMargin: 24
            property int dialogPadding: 24
            property int dialogMargin: 16
            
            property int animationFast: 150
            property int animationMedium: 300
            property int animationSlow: 500
            property int animationXSlow: 800
            
            property int zIndexBase: 0
            property int zIndexRaised: 10
            property int zIndexFloating: 100
            property int zIndexModal: 1000
            property int zIndexPopover: 1100
            property int zIndexTooltip: 1200
            property int zIndexNotification: 1300
            
            property int elevationNone: 0
            property int elevationLow: 1
            property int elevationMedium: 2
            property int elevationHigh: 3
            property int elevationHighest: 4
            
            property int breakpointXs: 576
            property int breakpointSm: 768
            property int breakpointMd: 992
            property int breakpointLg: 1200
            property int breakpointXl: 1400
            
            function getSpacing(multiplier) {
                return unit * multiplier
            }
            
            function getRadius(size) {
                switch(size) {
                    case "xs": return radiusXs
                    case "sm": return radiusSm
                    case "md": return radiusMd
                    case "lg": return radiusLg
                    case "xl": return radiusXl
                    case "xxl": return radiusXxl
                    case "full": return radiusFull
                    default: return radiusMd
                }
            }
            
            function getIconSize(size) {
                switch(size) {
                    case "xs": return iconXs
                    case "sm": return iconSm
                    case "md": return iconMd
                    case "lg": return iconLg
                    case "xl": return iconXl
                    case "xxl": return iconXxl
                    default: return iconMd
                }
            }
        }
    }
    
    // Window styling
    color: theme.colors.background
    
    readonly property bool showSpacer: requestBuilder ? requestBuilder.isWSorZMQ : false

    // Main layout with sidebar
    RowLayout {
        anchors.fill: parent
        anchors.bottomMargin: theme.spacing.footerHeight // Reserve space for status bar
        spacing: 0
        
        // Sidebar navigation
        Components.Sidebar {
            id: appSidebar
            Layout.fillHeight: true
            theme: mainWindow.theme
            workspaceModel: mainWindow.workspaceModel
            onProtocolSelected: {
                requestManager.currentProtocol = protocol
            }
            
            onWorkspaceClicked: {
                console.log("Workspace clicked - TODO: Implement workspace management")
            }
            
            onHistoryClicked: {
                console.log("History clicked - TODO: Implement history panel")
            }
            
            onSettingsClicked: {
                console.log("Settings clicked - TODO: Implement settings dialog")
            }
        }
        
        // Main content area
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0
            
            // Header bar (simplified with sidebar)
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: theme.spacing.headerHeight
                color: theme.colors.surface
                border.width: 1
                border.color: theme.colors.outlineVariant
                z: theme.spacing.zIndexRaised
                
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: theme.spacing.md
                    
                    Text {
                        text: `${requestManager.currentProtocol} API Testing`
                        font: theme.typography.headlineSmall
                        color: theme.colors.surfaceText
                    }
                    
                    Item { Layout.fillWidth: true }
                    
                    // Connection status indicator
                    Rectangle {
                        Layout.preferredWidth: 12
                        Layout.preferredHeight: 12
                        radius: 6
                        color: requestManager.isConnected ? theme.colors.success : theme.colors.outline
                        visible: requestManager.currentProtocol !== "REST"
                        
                        SequentialAnimation on opacity {
                            running: requestManager.isConnected && requestManager.currentProtocol !== "REST"
                            loops: Animation.Infinite
                            NumberAnimation { from: 1; to: 0.3; duration: 1000 }
                            NumberAnimation { from: 0.3; to: 1; duration: 1000 }
                        }
                    }
                    
                    Text {
                        text: requestManager.isConnected ? "Connected" : "Disconnected"
                        font: theme.typography.labelMedium
                        color: requestManager.isConnected ? theme.colors.success : theme.colors.outline
                        visible: requestManager.currentProtocol !== "REST"
                    }
                }
            }

            // Main content area with improved layout
            SplitView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                orientation: Qt.Vertical
                
                // Request builder section
                ModernCard {
                    SplitView.fillWidth: true
                    SplitView.preferredHeight: parent.height * 0.6
                    SplitView.minimumHeight: 400
                    elevation: theme.spacing.elevationLow
                    
                    RequestBuilder {
                        id: requestBuilder
                        anchors.fill: parent
                        anchors.margins: 0 // Card already provides margins
                        requestManager: requestManager
                    }
                }

                // Response section (only for REST)
                ModernCard {
                    SplitView.fillWidth: true
                    SplitView.fillHeight: true
                    SplitView.minimumHeight: 200
                    visible: requestManager.currentProtocol === "REST"
                    elevation: theme.spacing.elevationLow
                    
                                    ResponseViewer {
                    id: responseViewer
                    anchors.fill: parent
                    anchors.margins: 0 // Card already provides margins
                    responseModel: responseModel
                    requestManager: requestManager
                }
                }
            }
        }
    }

    // Loading overlay for the entire application
    LoadingOverlay {
        id: appLoadingOverlay
        anchors.fill: parent
        size: LoadingOverlay.Size.Medium
        // Will be controlled by various operations
    }
    
    // Error banner for application-wide error notifications
    ErrorBanner {
        id: appErrorBanner
        anchors {
            top: parent.top
            topMargin: theme.spacing.headerHeight + theme.spacing.sm
            left: parent.left
            right: parent.right
            margins: theme.spacing.md
        }
        z: theme.spacing.zIndexNotification
        autoHideDelay: 5000 // Auto-hide after 5 seconds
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
                text: `v1.0.0`
                font: theme.typography.bodySmall
                color: theme.colors.surfaceVariantText
            }
        }
    }
} 

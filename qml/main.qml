import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import FlowDriver.UI 1.0
import "components" as Components
import "views" as Views

ApplicationWindow {
    id: mainWindow
    visible: true
    width: 1200
    height: 800
    title: "FlowDriver"
    minimumWidth: 800
    minimumHeight: 600
    // Inline theme object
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
            property color restColor: "#4CAF50"
            property color grpcColor: "#2196F3"
            property color websocketColor: "#FF9800"
            property color zeromqColor: "#9C27B0"
            property color http1xx: "#1976D2"
            property color http2xx: "#2E7D32"
            property color http3xx: "#F57C00"
            property color http4xx: "#B3261E"
            property color http5xx: "#D32F2F"
        }
        property QtObject typography: QtObject {
            property font headlineSmall: Qt.font({ family: "Inter", pixelSize: 24, weight: Font.Medium })
            property font labelMedium: Qt.font({ family: "Inter", pixelSize: 12, weight: Font.Medium })
            property font bodySmall: Qt.font({ family: "Inter", pixelSize: 12, weight: Font.Normal })
            property font bodyMedium: Qt.font({ family: "Inter", pixelSize: 14, weight: Font.Normal })
        }
        property QtObject spacing: QtObject {
            property int unit: 8
            property int sm: 8
            property int md: 16
            property int headerHeight: 64
            property int footerHeight: 48
            property int elevationLow: 1
            property int zIndexRaised: 10
            property int zIndexNotification: 1300
        }
    }
    
    // Main layout
    ColumnLayout {
        anchors.fill: parent
        anchors.bottomMargin: theme.spacing.footerHeight
        spacing: 0
        
        // Header removed (selection is in RequestBuilder)
        
        // Main content area with improved layout
        SplitView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            orientation: Qt.Vertical
            
            // Request builder section
            ModernCard {
                theme: mainWindow.theme
                SplitView.fillWidth: true
                SplitView.preferredHeight: parent.height * 0.6
                SplitView.minimumHeight: 400
                elevation: theme.spacing.elevationLow
                
                RequestBuilder {
                    id: requestBuilder
                    anchors.fill: parent
                    anchors.margins: 0 // Card already provides margins
                    requestManager: requestManager
                    theme: mainWindow.theme
                }
            }
            
            // Response section (only for REST)
            ModernCard {
                theme: mainWindow.theme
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
        // Will be controlled by various operations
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
                text: app.applicationVersion && app.applicationVersion.length > 0 ? `v${app.applicationVersion}` : ""
                font: theme.typography.bodySmall
                color: theme.colors.surfaceVariantText
            }
        }
    }
} 

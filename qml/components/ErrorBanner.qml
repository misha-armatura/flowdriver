import QtQuick
import QtQuick.Controls
import "../theme" as ThemePkg

Rectangle {
    id: errorBanner
    
    // Get theme from parent or fallback to Theme singleton
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : ThemePkg.Theme
    
    // Public properties
    property bool isVisible: false
    property string message: ""
    property string title: "Error"
    property int severity: ErrorBanner.Severity.Error
    property bool dismissible: true
    property int autoHideDelay: 0 // 0 = no auto hide
    
    // Severity levels
    enum Severity {
        Info,
        Warning,
        Error,
        Success
    }
    
    // Sizing
    implicitHeight: isVisible ? (contentColumn.implicitHeight + theme.spacing.md * 2) : 0
    visible: isVisible
    radius: theme.spacing.radiusSm
    
    // Background color based on severity
    color: getSeverityColor()
    border.width: 1
    border.color: getSeverityBorderColor()
    
    // Smooth height animation
    Behavior on implicitHeight {
        NumberAnimation {
            duration: theme.spacing.animationMedium
            easing.type: Easing.OutCubic
        }
    }
    
    // Slide in animation
    transform: Translate {
        y: isVisible ? 0 : -errorBanner.height
        Behavior on y {
            NumberAnimation {
                duration: theme.spacing.animationMedium
                easing.type: Easing.OutCubic
            }
        }
    }
    
    // Auto-hide timer
    Timer {
        id: autoHideTimer
        interval: autoHideDelay
        repeat: false
        onTriggered: hide()
    }
    
    // Content
    Column {
        id: contentColumn
        anchors {
            left: parent.left
            right: dismissible ? closeButton.left : parent.right
            top: parent.top
            margins: theme.spacing.md
        }
        spacing: theme.spacing.xs
        
        // Title
        Text {
            text: title
            font: theme.typography.titleSmall
            color: getSeverityTextColor()
            visible: title !== ""
        }
        
        // Message
        Text {
            text: message
            font: theme.typography.bodyMedium
            color: getSeverityTextColor()
            wrapMode: Text.Wrap
            width: parent.width
        }
    }
    
    // Close button
    Button {
        id: closeButton
        anchors {
            right: parent.right
            top: parent.top
            margins: theme.spacing.sm
        }
        width: theme.spacing.iconMd
        height: theme.spacing.iconMd
        visible: dismissible
        
        background: Rectangle {
            color: "transparent"
            radius: theme.spacing.radiusSm
            
            Rectangle {
                anchors.fill: parent
                color: getSeverityTextColor()
                opacity: parent.parent.hovered ? 0.1 : 0
                radius: parent.radius
                
                Behavior on opacity {
                    NumberAnimation { duration: theme.spacing.animationFast }
                }
            }
        }
        
        contentItem: Text {
            text: "×"
            font.pixelSize: 18
            font.weight: Font.Bold
            color: getSeverityTextColor()
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        
        onClicked: hide()
    }
    
    // Utility functions
    function getSeverityColor() {
        switch(severity) {
            case ErrorBanner.Severity.Info: return theme.colors.infoContainer
            case ErrorBanner.Severity.Warning: return theme.colors.warningContainer
            case ErrorBanner.Severity.Success: return theme.colors.successContainer
            default: return theme.colors.errorContainer // Error
        }
    }
    
    function getSeverityBorderColor() {
        switch(severity) {
            case ErrorBanner.Severity.Info: return theme.colors.info
            case ErrorBanner.Severity.Warning: return theme.colors.warning
            case ErrorBanner.Severity.Success: return theme.colors.success
            default: return theme.colors.error // Error
        }
    }
    
    function getSeverityTextColor() {
        switch(severity) {
            case ErrorBanner.Severity.Info: return theme.colors.infoContainerText
            case ErrorBanner.Severity.Warning: return theme.colors.warningContainerText
            case ErrorBanner.Severity.Success: return theme.colors.successContainerText
            default: return theme.colors.errorContainerText // Error
        }
    }
    
    // Public methods
    function show(errorMessage, errorTitle = "", errorSeverity = ErrorBanner.Severity.Error) {
        message = errorMessage
        if (errorTitle !== "") title = errorTitle
        severity = errorSeverity
        isVisible = true
        
        if (autoHideDelay > 0) {
            autoHideTimer.start()
        }
    }
    
    function hide() {
        isVisible = false
        autoHideTimer.stop()
    }
    
    function showError(msg, title = "Error") {
        show(msg, title, ErrorBanner.Severity.Error)
    }
    
    function showWarning(msg, title = "Warning") {
        show(msg, title, ErrorBanner.Severity.Warning)
    }
    
    function showInfo(msg, title = "Info") {
        show(msg, title, ErrorBanner.Severity.Info)
    }
    
    function showSuccess(msg, title = "Success") {
        show(msg, title, ErrorBanner.Severity.Success)
    }
} 
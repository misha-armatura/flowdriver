import QtQuick
import QtQuick.Controls
import "../theme"

Rectangle {
    id: errorBanner
    
    property bool isVisible: false
    property string message: ""
    property string title: "Error"
    property int severity: ErrorBanner.Severity.Error
    property bool dismissible: true
    property int autoHideDelay: 0 // 0 = no auto hide
    
    enum Severity {
        Info,
        Warning,
        Error,
        Success
    }
    
    implicitHeight: isVisible ? (contentColumn.implicitHeight + Spacing.xl) : 0
    visible: isVisible
    radius: Spacing.radiusMd
    
    // Background color based on severity
    color: getSeverityColor()
    border.width: 1
    border.color: getSeverityBorderColor()
    
    // Smooth height animation
    Behavior on implicitHeight {
        NumberAnimation {
            duration: Spacing.animationMedium
            easing.type: Easing.OutCubic
        }
    }
    
    // Slide in animation
    transform: Translate {
        y: isVisible ? 0 : -errorBanner.height
        Behavior on y {
            NumberAnimation {
                duration: Spacing.animationMedium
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
            margins: Spacing.md
        }
        spacing: Spacing.xs
        
        // Title
        Text {
            text: title
            font.pixelSize: 14
            font.weight: Font.Medium
            font.family: "Inter"
            color: getSeverityTextColor()
            visible: title !== ""
        }
        
        // Message
        Text {
            text: message
            font.pixelSize: 14
            font.family: "Inter"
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
            margins: Spacing.sm
        }
        width: Spacing.iconMd
        height: Spacing.iconMd
        visible: dismissible
        
        background: Rectangle {
            color: "transparent"
            radius: Spacing.radiusSm
            
            Rectangle {
                anchors.fill: parent
                color: getSeverityTextColor()
                opacity: parent.parent.hovered ? 0.1 : 0
                radius: parent.radius
                
                Behavior on opacity {
                    NumberAnimation { duration: Spacing.animationFast }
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
            case ErrorBanner.Severity.Info: return Colors.infoContainer
            case ErrorBanner.Severity.Warning: return Colors.warningContainer
            case ErrorBanner.Severity.Success: return Colors.successContainer
            default: return Colors.errorContainer
        }
    }
    
    function getSeverityBorderColor() {
        switch(severity) {
            case ErrorBanner.Severity.Info: return Colors.info
            case ErrorBanner.Severity.Warning: return Colors.warning
            case ErrorBanner.Severity.Success: return Colors.success
            default: return Colors.error
        }
    }
    
    function getSeverityTextColor() {
        switch(severity) {
            case ErrorBanner.Severity.Info: return Colors.infoContainerText
            case ErrorBanner.Severity.Warning: return Colors.warningContainerText
            case ErrorBanner.Severity.Success: return Colors.successContainerText
            default: return Colors.errorContainerText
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

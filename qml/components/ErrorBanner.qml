import QtQuick
import QtQuick.Controls

Rectangle {
    id: errorBanner
    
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
    implicitHeight: isVisible ? (contentColumn.implicitHeight + 32) : 0
    visible: isVisible
    radius: 8
    
    // Background color based on severity
    color: getSeverityColor()
    border.width: 1
    border.color: getSeverityBorderColor()
    
    // Smooth height animation
    Behavior on implicitHeight {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutCubic
        }
    }
    
    // Slide in animation
    transform: Translate {
        y: isVisible ? 0 : -errorBanner.height
        Behavior on y {
            NumberAnimation {
                duration: 300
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
            margins: 16
        }
        spacing: 4
        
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
            margins: 8
        }
        width: 24
        height: 24
        visible: dismissible
        
        background: Rectangle {
            color: "transparent"
            radius: 4
            
            Rectangle {
                anchors.fill: parent
                color: getSeverityTextColor()
                opacity: parent.parent.hovered ? 0.1 : 0
                radius: parent.radius
                
                Behavior on opacity {
                    NumberAnimation { duration: 150 }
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
            case ErrorBanner.Severity.Info: return "#E3F2FD"      // Light blue
            case ErrorBanner.Severity.Warning: return "#FFF3E0"   // Light orange
            case ErrorBanner.Severity.Success: return "#E8F5E8"   // Light green
            default: return "#FFEBEE" // Light red for Error
        }
    }
    
    function getSeverityBorderColor() {
        switch(severity) {
            case ErrorBanner.Severity.Info: return "#2196F3"      // Blue
            case ErrorBanner.Severity.Warning: return "#FF9800"   // Orange
            case ErrorBanner.Severity.Success: return "#4CAF50"   // Green
            default: return "#F44336" // Red for Error
        }
    }
    
    function getSeverityTextColor() {
        switch(severity) {
            case ErrorBanner.Severity.Info: return "#0D47A1"      // Dark blue
            case ErrorBanner.Severity.Warning: return "#E65100"   // Dark orange
            case ErrorBanner.Severity.Success: return "#1B5E20"   // Dark green
            default: return "#B71C1C" // Dark red for Error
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
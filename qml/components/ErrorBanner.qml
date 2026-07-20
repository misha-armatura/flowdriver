// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import Qt5Compat.GraphicalEffects
import "../theme"

Item {
    id: errorBanner

    property bool isVisible: false
    property string message: ""
    property string title: ""
    property int severity: ErrorBanner.Severity.Error
    property bool dismissible: true
    property int autoHideDelay: 4000 // 4 seconds default

    enum Severity {
        Info,
        Warning,
        Error,
        Success
    }

    anchors.fill: parent
    z: 9999  // Float above everything

    // Toast notification
    Rectangle {
        id: toast
        anchors.horizontalCenter: parent.horizontalCenter
        y: isVisible ? 16 : -height - 20
        width: Math.min(parent.width - 32, 400)
        height: contentColumn.implicitHeight + 24
        radius: Spacing.radiusMd
        visible: isVisible

        // Background color based on severity
        color: getSeverityColor()
        border.width: 1
        border.color: getSeverityBorderColor()

        // Shadow
        layer.enabled: true
        layer.effect: DropShadow {
            horizontalOffset: 0
            verticalOffset: 4
            radius: 12
            samples: 25
            color: "#40000000"
        }

        // Slide animation
        Behavior on y {
            NumberAnimation {
                duration: 300
                easing.type: Easing.OutCubic
            }
        }

        // Content
        Column {
            id: contentColumn
            anchors {
                left: parent.left
                right: dismissible ? closeButton.left : parent.right
                top: parent.top
                margins: 12
            }
            spacing: Spacing.xs

            // Title
            Text {
                text: title
                font.pixelSize: 14
                font.weight: Font.Medium
                font.family: Typography.primaryFont
                color: getSeverityTextColor()
                visible: title !== ""
            }

            // Message
            Text {
                text: message
                font.pixelSize: 14
                font.family: Typography.primaryFont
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
    }

    // Auto-hide timer
    Timer {
        id: autoHideTimer
        interval: autoHideDelay
        repeat: false
        onTriggered: hide()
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

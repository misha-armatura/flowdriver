// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import "../theme"

Item {
    id: loadingOverlay
    
    property bool isVisible: false
    property string message: "Loading..."
    property bool blocking: true
    property real backgroundOpacity: 0.6
    
    enum Size {
        Small,
        Medium,
        Large
    }
    property int size: LoadingOverlay.Size.Medium
    
    anchors.fill: parent
    z: 2000
    visible: isVisible
    opacity: isVisible ? 1 : 0
    
    // Smooth opacity animation
    Behavior on opacity {
        NumberAnimation { 
            duration: Spacing.animationFast
            easing.type: Easing.OutCubic
        }
    }
    
    // Background overlay
    Rectangle {
        anchors.fill: parent
        color: Colors.secondaryText
        opacity: backgroundOpacity
        visible: blocking
        
        MouseArea {
            anchors.fill: parent
            enabled: blocking
            hoverEnabled: false
        }
    }
    
    // Loading dialog
    Rectangle {
        id: loadingDialog
        anchors.centerIn: parent
        width: 280
        height: 140
        radius: Spacing.radiusMd
        color: Colors.surface
        
        // Shadow
        Rectangle {
            anchors.fill: parent
            anchors.topMargin: Spacing.xs
            anchors.leftMargin: 2
            radius: parent.radius
            color: Colors.cardElevation
            z: -1
        }
        
        Column {
            anchors.centerIn: parent
            spacing: Spacing.lg
            
            // Green circle
            Rectangle {
                width: Spacing.iconXl
                height: Spacing.iconXl
                radius: Spacing.iconXl / 2
                color: Colors.primary
                anchors.horizontalCenter: parent.horizontalCenter
                
                // Inner white circle
                Rectangle {
                    width: Spacing.iconMd
                    height: Spacing.iconMd
                    radius: Spacing.iconMd / 2
                    color: Colors.primaryText
                    anchors.centerIn: parent
                    
                    // Small green dot in center
                    Rectangle {
                        width: Spacing.xs * 1.5
                        height: Spacing.xs * 1.5
                        radius: Spacing.xs * 0.75
                        color: Colors.primary
                        anchors.centerIn: parent
                    }
                }
            }
            
            // Loading message
            Text {
                text: message
                font.family: Typography.primaryFont
                font.pixelSize: 14
                font.weight: Font.Medium
                color: Colors.backgroundText
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                visible: message !== ""
            }
        }
    }
    
    // Utility functions
    function getContainerSize() {
        switch(size) {
            case LoadingOverlay.Size.Small: return 80
            case LoadingOverlay.Size.Large: return 160
            default: return 120 // Medium
        }
    }
    
    function getSpinnerSize() {
        switch(size) {
            case LoadingOverlay.Size.Small: return 24
            case LoadingOverlay.Size.Large: return 48
            default: return 32 // Medium
        }
    }
    
    function getSpinnerStroke() {
        switch(size) {
            case LoadingOverlay.Size.Small: return 2
            case LoadingOverlay.Size.Large: return 4
            default: return 3 // Medium
        }
    }
    
    function getMessageFont() {
        return Qt.font({ family: Typography.primaryFont, pixelSize: 14, weight: Font.Medium })
    }
    
    // Public methods
    function show(loadingMessage = "") {
        if (loadingMessage !== "") {
            message = loadingMessage
        }
        isVisible = true
    }
    
    function hide() {
        isVisible = false
    }
}

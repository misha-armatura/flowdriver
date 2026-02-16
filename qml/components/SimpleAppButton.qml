// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import "../theme"

Button {
    id: root
    
    property string emoji: ""
    property bool loading: false
    
    // Button variants
    enum Variant {
        Primary,        // Green filled button
        Secondary,      // Light gray filled button  
        Destructive,    // Red for dangerous actions
        Plain,          // Text only button
        Outline         // Outlined button
    }
    property int variant: SimpleAppButton.Variant.Primary
    
    // Layout
    implicitWidth: Math.max(120, contentItem.implicitWidth + leftPadding + rightPadding)
    implicitHeight: 44
    
    // Padding
    leftPadding: 20
    rightPadding: 20
    topPadding: 12
    bottomPadding: 12
    
    // Custom background
    background: Rectangle {
        radius: Spacing.radiusMd
        color: getBackgroundColor()
        border.width: getBorderWidth()
        border.color: getBorderColor()
        
        // Hover effect
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: getHoverColor()
            opacity: root.hovered ? 0.1 : 0
            
            Behavior on opacity {
                NumberAnimation { duration: 150 }
            }
        }
        
        // Press effect
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Colors.secondaryText
            opacity: root.pressed ? 0.1 : 0
            
            Behavior on opacity {
                NumberAnimation { duration: 150 }
            }
        }
        
        // Loading overlay
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: parent.color
            opacity: loading ? 0.8 : 0
            visible: loading
            
            Behavior on opacity {
                NumberAnimation { duration: 150 }
            }
        }
    }
    
    // Custom content
    contentItem: Item {
        implicitWidth: contentRow.implicitWidth
        implicitHeight: contentRow.implicitHeight
        
        Row {
            id: contentRow
            spacing: emoji !== "" ? Spacing.sm : 0
            anchors.centerIn: parent
        
            // Loading spinner
            Rectangle {
                width: visible ? 16 : 0
                height: 16
                radius: Spacing.radiusMd
                color: "transparent"
                border.width: 2
                border.color: getTextColor()
                visible: loading
                anchors.verticalCenter: parent.verticalCenter
                
                Rectangle {
                    width: 4
                    height: 4
                    radius: 2
                    color: getTextColor()
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    
                    SequentialAnimation on opacity {
                        running: loading
                        loops: Animation.Infinite
                        
                        NumberAnimation { from: 0.4; to: 1.0; duration: 500 }
                        NumberAnimation { from: 1.0; to: 0.4; duration: 500 }
                    }
                }
            }
            
            // Emoji
            Text {
                text: emoji
                font.pixelSize: 16
                visible: emoji !== "" && !loading
                anchors.verticalCenter: parent.verticalCenter
            }
            
            // Button text
            Text {
                text: root.text
                font.pixelSize: 14
                font.weight: variant === SimpleAppButton.Variant.Primary ? Font.Bold : Font.Medium
                font.family: "Inter"
                color: getTextColor()
                visible: !loading
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
    
    // Utility functions
    function getBackgroundColor() {
        if (!enabled) return Colors.surfaceVariant
        
        switch(variant) {
            case SimpleAppButton.Variant.Primary: return Colors.primary
            case SimpleAppButton.Variant.Secondary: return Colors.surfaceVariant
            case SimpleAppButton.Variant.Destructive: return Colors.error
            case SimpleAppButton.Variant.Plain: return "transparent"
            case SimpleAppButton.Variant.Outline: return "transparent"
            default: return Colors.primary
        }
    }
    
    function getBorderWidth() {
        return variant === SimpleAppButton.Variant.Outline ? 1 : 0
    }
    
    function getBorderColor() {
        if (!enabled) return Colors.outlineVariant
        
        switch(variant) {
            case SimpleAppButton.Variant.Outline: return Colors.primary
            default: return "transparent"
        }
    }
    
    function getTextColor() {
        if (!enabled) return Colors.surfaceVariantText
        
        switch(variant) {
            case SimpleAppButton.Variant.Primary: return Colors.primaryText
            case SimpleAppButton.Variant.Secondary: return Colors.backgroundText
            case SimpleAppButton.Variant.Destructive: return Colors.errorText
            case SimpleAppButton.Variant.Plain: return Colors.primary
            case SimpleAppButton.Variant.Outline: return Colors.primary
            default: return Colors.primaryText
        }
    }
    
    function getHoverColor() {
        switch(variant) {
            case SimpleAppButton.Variant.Primary: return Colors.primaryText
            case SimpleAppButton.Variant.Secondary: return Colors.backgroundText
            case SimpleAppButton.Variant.Destructive: return Colors.errorText
            case SimpleAppButton.Variant.Plain: return Colors.primary
            case SimpleAppButton.Variant.Outline: return Colors.primary
            default: return Colors.primaryText
        }
    }
}

// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import "../theme"

Rectangle {
    id: modernCard
    
    property int elevation: Spacing.elevationLow
    property bool clickable: false
    property bool hovered: mouseArea.containsMouse
    property alias contentItem: contentContainer.children
    
    // Styling
    radius: Spacing.radiusMd
    color: Colors.surface
    border.width: 1
    border.color: Colors.outlineVariant
    
    // Default sizing
    implicitWidth: 280
    implicitHeight: contentContainer.implicitHeight + Spacing.cardPadding * 2
    
    // Content container
    Item {
        id: contentContainer
        anchors.fill: parent
        anchors.margins: Spacing.cardPadding
    }
    
    // Mouse interaction, if clickable is true
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: clickable
        hoverEnabled: clickable
        cursorShape: clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        
        onClicked: modernCard.clicked()
    }
    
    // Elevation effect using border
    Rectangle {
        anchors.fill: parent
        anchors.margins: -1
        radius: parent.radius + 1
        color: "transparent"
        border.width: elevation > 0 ? 1 : 0
        border.color: Colors.cardElevation
        z: -1
    }
    
    // Hover effect for clickable cards
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Colors.surfaceText
        opacity: clickable && hovered ? 0.04 : 0
        
        Behavior on opacity {
            NumberAnimation { duration: Spacing.animationFast }
        }
    }
    
    // Press effect for clickable cards
    scale: clickable && mouseArea.pressed ? 0.98 : 1.0
    Behavior on scale {
        NumberAnimation { duration: Spacing.animationFast }
    }
    
    // Signals
    signal clicked()
} 

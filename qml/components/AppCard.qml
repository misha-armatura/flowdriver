import QtQuick
import QtQuick.Controls
import "../theme" as ThemePkg

Rectangle {
    id: root
    
    // Get theme from parent or use singleton
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : ThemePkg.Theme
    
    // Card variants
    enum Variant {
        Elevated,      // Subtle shadow
        Outlined,      // Border only
        Filled,        // Background color
        Plain          // Minimal styling
    }
    
    enum Size {
        Small,
        Medium,
        Large
    }
    
    // Public properties
    property int variant: AppCard.Variant.Elevated
    property int size: AppCard.Size.Medium
    property string emoji: ""               // Header emoji
    property string title: ""               // Card title
    property string subtitle: ""            // Card subtitle
    property bool interactive: false       // Whether card is clickable
    property bool selected: false          // Selection state
    property alias content: contentLoader.sourceComponent  // Card content
    
    // Signals
    signal clicked()
    signal doubleClicked()
    
    // Card configuration
    color: getBackgroundColor()
    radius: getRadius()
    border.width: getBorderWidth()
    border.color: getBorderColor()
    
    implicitWidth: getImplicitWidth()
    implicitHeight: getImplicitHeight()
    
    // Smooth transitions
    Behavior on color {
        ColorAnimation { duration: theme.spacing.animationFast }
    }
    
    Behavior on border.color {
        ColorAnimation { duration: theme.spacing.animationFast }
    }
    
    // Shadow effect for elevated cards (simplified for compatibility)
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: getElevation()
        anchors.leftMargin: 1
        radius: parent.radius
        color: theme.colors.cardElevation
        z: -1
        visible: variant === AppCard.Variant.Elevated
    }
    
    // Hover effect for interactive cards
    Rectangle {
        id: hoverOverlay
        anchors.fill: parent
        radius: parent.radius
        color: theme.colors.surfaceText
        opacity: interactive && mouseArea.containsMouse ? 0.04 : 0
        
        Behavior on opacity {
            NumberAnimation { duration: theme.spacing.animationFast }
        }
    }
    
    // Press effect for interactive cards
    Rectangle {
        id: pressOverlay
        anchors.fill: parent
        radius: parent.radius
        color: theme.colors.surfaceText
        opacity: interactive && mouseArea.pressed ? 0.08 : 0
        
        Behavior on opacity {
            NumberAnimation { duration: 100 }
        }
    }
    
    // Selection indicator
    Rectangle {
        id: selectionIndicator
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: selected ? 4 : 0
        color: theme.colors.primary
        radius: 2
        
        Behavior on width {
            NumberAnimation { duration: theme.spacing.animationFast; easing.type: Easing.OutCubic }
        }
    }
    
    // Card content
    Column {
        id: cardContent
        anchors.fill: parent
        anchors.margins: getPadding()
        anchors.leftMargin: getPadding() + (selected ? 4 : 0)
        spacing: theme.spacing.sm
        
        // Header section
        Row {
            id: headerRow
            width: parent.width
            spacing: theme.spacing.sm
            visible: emoji !== "" || title !== "" || subtitle !== ""
            
            // Emoji
            Text {
                text: emoji
                font.pixelSize: getTitleFontSize() + 2
                anchors.verticalCenter: headerTextColumn.verticalCenter
                visible: emoji !== ""
            }
            
            // Title and subtitle
            Column {
                id: headerTextColumn
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - (emoji !== "" ? (font.pixelSize + theme.spacing.sm) : 0)
                spacing: 2
                
                Text {
                    text: title
                    font: getTitleFont()
                    color: theme.colors.surfaceText
                    visible: title !== ""
                    elide: Text.ElideRight
                    width: parent.width
                }
                
                Text {
                    text: subtitle
                    font: getSubtitleFont()
                    color: theme.colors.surfaceVariantText
                    visible: subtitle !== ""
                    elide: Text.ElideRight
                    width: parent.width
                }
            }
        }
        
        // Content section
        Loader {
            id: contentLoader
            width: parent.width
            visible: sourceComponent !== null
        }
    }
    
    // Mouse interaction
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: interactive
        hoverEnabled: interactive
        cursorShape: interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        
        onClicked: root.clicked()
        onDoubleClicked: root.doubleClicked()
    }
    
    // Transform effect on press
    transform: Scale {
        origin.x: root.width / 2
        origin.y: root.height / 2
        xScale: interactive && mouseArea.pressed ? 0.995 : 1.0
        yScale: interactive && mouseArea.pressed ? 0.995 : 1.0
        
        Behavior on xScale {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }
        Behavior on yScale {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }
    }
    
    // Utility functions
    function getBackgroundColor() {
        if (variant === AppCard.Variant.Plain) return "transparent"
        if (selected && interactive) return theme.colors.surfaceContainer
        return theme.colors.cardBackground
    }
    
    function getBorderColor() {
        if (variant === AppCard.Variant.Outlined) {
            return selected ? theme.colors.primary : theme.colors.outline
        }
        return "transparent"
    }
    
    function getBorderWidth() {
        if (variant === AppCard.Variant.Outlined) {
            return selected ? 2 : 1
        }
        return 0
    }
    
    function getRadius() {
        switch(size) {
            case AppCard.Size.Small: return theme.spacing.radiusSm
            case AppCard.Size.Large: return theme.spacing.radiusLg
            default: return theme.spacing.radiusMd
        }
    }
    
    function getPadding() {
        switch(size) {
            case AppCard.Size.Small: return theme.spacing.sm
            case AppCard.Size.Large: return theme.spacing.xl
            default: return theme.spacing.md
        }
    }
    
    function getElevation() {
        switch(size) {
            case AppCard.Size.Small: return 1
            case AppCard.Size.Large: return 3
            default: return 2
        }
    }
    
    function getImplicitWidth() {
        switch(size) {
            case AppCard.Size.Small: return 200
            case AppCard.Size.Large: return 400
            default: return 300
        }
    }
    
    function getImplicitHeight() {
        var headerHeight = (emoji !== "" || title !== "" || subtitle !== "") ? 
            (getTitleFontSize() + (subtitle !== "" ? getSubtitleFontSize() + 2 : 0)) : 0
        
        switch(size) {
            case AppCard.Size.Small: return Math.max(80, headerHeight + getPadding() * 2)
            case AppCard.Size.Large: return Math.max(160, headerHeight + getPadding() * 2)
            default: return Math.max(120, headerHeight + getPadding() * 2)
        }
    }
    
    function getTitleFont() {
        switch(size) {
            case AppCard.Size.Small: return theme.typography.titleSmall
            case AppCard.Size.Large: return theme.typography.titleLarge
            default: return theme.typography.titleMedium
        }
    }
    
    function getSubtitleFont() {
        return theme.typography.bodySmall
    }
    
    function getTitleFontSize() {
        switch(size) {
            case AppCard.Size.Small: return 14
            case AppCard.Size.Large: return 22
            default: return 16
        }
    }
    
    function getSubtitleFontSize() {
        return 12
    }
}
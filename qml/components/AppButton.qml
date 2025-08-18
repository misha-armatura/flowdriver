import QtQuick
import QtQuick.Controls
import "../theme" as ThemePkg

Button {
    id: control
    
    // Get theme from parent or use singleton
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : ThemePkg.Theme
    
    // Button variants - Apple HIG inspired
    enum Variant {
        Primary,        // Green filled button
        Secondary,      // Light gray filled button  
        Destructive,    // Red for dangerous actions
        Plain,          // Text only button
        Outline         // Outlined button
    }
    
    enum Size {
        Small,
        Medium,
        Large
    }
    
    // Public properties
    property int variant: AppButton.Variant.Primary
    property int size: AppButton.Size.Medium
    property string emoji: ""           // Emoji for the button
    property string iconName: ""        // Icon name
    property bool loading: false        // Loading state
    property bool fullWidth: false     // Full width button
    property bool prominent: false     // Extra prominent styling
    
    // Computed properties
    readonly property color backgroundColor: getBackgroundColor()
    readonly property color textColor: getTextColor()
    readonly property color borderColor: getBorderColor()
    readonly property real buttonRadius: getRadius()
    readonly property int buttonHeight: getHeight()
    readonly property font buttonFont: getFont()
    
    // Button configuration
    implicitWidth: fullWidth ? -1 : Math.max(getMinWidth(), implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: buttonHeight
    
    topPadding: getSizePadding()
    bottomPadding: getSizePadding()
    leftPadding: getSizePadding() * 2
    rightPadding: getSizePadding() * 2
    spacing: theme.spacing.sm
    
    // Background with smooth transitions
    background: Rectangle {
        id: backgroundRect
        radius: buttonRadius
        color: backgroundColor
        border.width: variant === AppButton.Variant.Outline ? 1 : 0
        border.color: borderColor
        
        // Smooth color transitions
        Behavior on color {
            ColorAnimation { duration: theme.spacing.animationFast }
        }
        
        Behavior on border.color {
            ColorAnimation { duration: theme.spacing.animationFast }
        }
        
        // Hover effect overlay
        Rectangle {
            id: hoverOverlay
            anchors.fill: parent
            radius: parent.radius
            color: getHoverColor()
            opacity: control.hovered ? getHoverOpacity() : 0
            
            Behavior on opacity {
                NumberAnimation { duration: theme.spacing.animationFast; easing.type: Easing.OutCubic }
            }
        }
        
        // Press effect overlay
        Rectangle {
            id: pressOverlay
            anchors.fill: parent
            radius: parent.radius
            color: getPressColor()
            opacity: control.pressed ? getPressOpacity() : 0
            
            Behavior on opacity {
                NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
            }
        }
        
        // Focus ring
        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            radius: parent.radius + 2
            color: "transparent"
            border.width: control.activeFocus ? 2 : 0
            border.color: theme.colors.primary
            opacity: control.activeFocus ? 0.6 : 0
            
            Behavior on opacity {
                NumberAnimation { duration: theme.spacing.animationFast }
            }
        }
        
        // Subtle shadow for elevated appearance (simplified for compatibility)
        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 1
            radius: parent.radius
            color: "#00000015"
            z: -1
            visible: variant === AppButton.Variant.Primary || prominent
        }
    }
    
    // Content with emoji, icon and text
    contentItem: Row {
        spacing: control.spacing
        
        // Loading indicator
        Item {
            width: visible ? theme.spacing.iconSm : 0
            height: theme.spacing.iconSm
            anchors.verticalCenter: parent.verticalCenter
            visible: loading
            
            AnimatedImage {
                anchors.centerIn: parent
                width: theme.spacing.iconSm
                height: theme.spacing.iconSm
                source: "data:image/svg+xml,%3Csvg width='24' height='24' viewBox='0 0 24 24' xmlns='http://www.w3.org/2000/svg'%3E%3Cstyle%3E.spinner_V8m1%7Btransform-origin:center;animation:spinner_zKoa 2s linear infinite%7D.spinner_V8m1 circle%7Bstroke-linecap:round;animation:spinner_YpZS 1.5s ease-in-out infinite%7D@keyframes spinner_zKoa%7B100%25%7Btransform:rotate(360deg)%7D%7D@keyframes spinner_YpZS%7B0%25%7Bstroke-dasharray:0 150;stroke-dashoffset:0%7D47.5%25%7Bstroke-dasharray:42 150;stroke-dashoffset:-16%7D95%25,100%25%7Bstroke-dasharray:42 150;stroke-dashoffset:-59%7D%7D%3C/style%3E%3Cg class='spinner_V8m1'%3E%3Ccircle cx='12' cy='12' r='9.5' fill='none' stroke='%23" + textColor.toString().slice(1) + "' stroke-width='3'%3E%3C/circle%3E%3C/g%3E%3C/svg%3E"
                playing: visible
            }
        }
        
        // Emoji
        Text {
            text: emoji
            font.pixelSize: size === AppButton.Size.Large ? 18 : size === AppButton.Size.Small ? 14 : 16
            anchors.verticalCenter: parent.verticalCenter
            visible: emoji !== "" && !loading
        }
        
        // Icon (if no emoji)
        Text {
            text: iconName
            font.family: "SF Symbols" // or your icon font
            font.pixelSize: getIconSize()
            color: textColor
            anchors.verticalCenter: parent.verticalCenter
            visible: iconName !== "" && emoji === "" && !loading
        }
        
        // Button text
        Text {
            text: control.text
            font: buttonFont
            color: textColor
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            anchors.verticalCenter: parent.verticalCenter
            visible: !loading || text !== ""
            
            Behavior on color {
                ColorAnimation { duration: theme.spacing.animationFast }
            }
        }
    }
    
    // Transform effect on press
    transform: Scale {
        origin.x: control.width / 2
        origin.y: control.height / 2
        xScale: control.pressed ? 0.98 : 1.0
        yScale: control.pressed ? 0.98 : 1.0
        
        Behavior on xScale {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }
        Behavior on yScale {
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }
    }
    
    // Utility functions
    function getBackgroundColor() {
        if (!enabled) return theme.colors.surfaceVariant
        
        switch(variant) {
            case AppButton.Variant.Primary: return theme.colors.primary
            case AppButton.Variant.Secondary: return theme.colors.surfaceContainer
            case AppButton.Variant.Destructive: return theme.colors.error
            case AppButton.Variant.Plain: return "transparent"
            case AppButton.Variant.Outline: return "transparent"
            default: return theme.colors.primary
        }
    }
    
    function getTextColor() {
        if (!enabled) return theme.colors.surfaceVariantText
        
        switch(variant) {
            case AppButton.Variant.Primary: return theme.colors.primaryText
            case AppButton.Variant.Secondary: return theme.colors.surfaceText
            case AppButton.Variant.Destructive: return theme.colors.errorText
            case AppButton.Variant.Plain: return theme.colors.primary
            case AppButton.Variant.Outline: return theme.colors.primary
            default: return theme.colors.primaryText
        }
    }
    
    function getBorderColor() {
        if (variant === AppButton.Variant.Outline) {
            return enabled ? theme.colors.outline : theme.colors.outlineVariant
        }
        return "transparent"
    }
    
    function getRadius() {
        switch(size) {
            case AppButton.Size.Small: return theme.spacing.radiusSm
            case AppButton.Size.Large: return theme.spacing.radiusLg
            default: return theme.spacing.radiusMd
        }
    }
    
    function getHeight() {
        switch(size) {
            case AppButton.Size.Small: return theme.spacing.buttonHeightSmall
            case AppButton.Size.Large: return theme.spacing.buttonHeightLarge
            default: return theme.spacing.buttonHeight
        }
    }
    
    function getSizePadding() {
        switch(size) {
            case AppButton.Size.Small: return theme.spacing.sm
            case AppButton.Size.Large: return theme.spacing.lg
            default: return theme.spacing.md
        }
    }
    
    function getFont() {
        switch(size) {
            case AppButton.Size.Small: return theme.typography.labelMedium
            case AppButton.Size.Large: return theme.typography.labelLarge
            default: return theme.typography.labelLarge
        }
    }
    
    function getMinWidth() {
        switch(size) {
            case AppButton.Size.Small: return 80
            case AppButton.Size.Large: return 120
            default: return 100
        }
    }
    
    function getIconSize() {
        switch(size) {
            case AppButton.Size.Small: return theme.spacing.iconSm
            case AppButton.Size.Large: return theme.spacing.iconLg
            default: return theme.spacing.iconMd
        }
    }
    
    function getHoverColor() {
        switch(variant) {
            case AppButton.Variant.Primary: return "#FFFFFF"
            case AppButton.Variant.Destructive: return "#FFFFFF"
            default: return theme.colors.surfaceText
        }
    }
    
    function getHoverOpacity() {
        switch(variant) {
            case AppButton.Variant.Primary: return 0.1
            case AppButton.Variant.Secondary: return 0.05
            case AppButton.Variant.Destructive: return 0.1
            case AppButton.Variant.Plain: return 0.08
            case AppButton.Variant.Outline: return 0.05
            default: return 0.1
        }
    }
    
    function getPressColor() {
        return getHoverColor()
    }
    
    function getPressOpacity() {
        return getHoverOpacity() * 2
    }
}
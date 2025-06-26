import QtQuick
import QtQuick.Controls

Button {
    id: modernButton
    
    // Get theme from parent
    property var theme: parent.theme || null
    
    // Button variants
    enum Variant {
        Primary,
        Secondary, 
        Outline,
        Ghost,
        Danger
    }
    
    // Public properties
    property int variant: ModernButton.Variant.Primary
    property string iconName: ""
    property int iconSize: theme.spacing.iconSm
    property bool loading: false
    property bool fullWidth: false
    
    // Size variants
    enum Size {
        Small,
        Medium,
        Large
    }
    property int size: ModernButton.Size.Medium
    
    // Styling
    implicitWidth: fullWidth ? parent.width : Math.max(contentItem.implicitWidth + leftPadding + rightPadding, 80)
    implicitHeight: getSizeHeight()
    leftPadding: getSizePadding()
    rightPadding: getSizePadding()
    topPadding: theme.spacing.sm
    bottomPadding: theme.spacing.sm
    
    // Remove default styling
    background: Rectangle {
        radius: theme.spacing.radiusMd
        color: getBackgroundColor()
        border.width: variant === ModernButton.Variant.Outline ? 1 : 0
        border.color: getBorderColor()
        
        // Hover effect
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: getHoverColor()
            opacity: modernButton.hovered ? 0.1 : 0
            
            Behavior on opacity {
                NumberAnimation { duration: theme.spacing.animationFast }
            }
        }
        
        // Focus indicator
        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            radius: parent.radius + 2
            color: "transparent"
            border.width: modernButton.visualFocus ? 2 : 0
            border.color: theme.colors.primary
            opacity: 0.7
        }
        
        // Press animation
        scale: modernButton.pressed ? 0.98 : 1.0
        Behavior on scale {
            NumberAnimation { duration: theme.spacing.animationFast }
        }
    }
    
    // Content layout
    contentItem: Row {
        spacing: theme.spacing.xs
        anchors.centerIn: parent
        
        // Loading indicator
        Item {
            width: loading ? theme.spacing.iconSm : 0
            height: theme.spacing.iconSm
            visible: loading
            
            Rectangle {
                width: theme.spacing.iconSm
                height: theme.spacing.iconSm
                radius: width / 2
                color: "transparent"
                border.width: 2
                border.color: getTextColor()
                opacity: 0.3
                
                Rectangle {
                    width: parent.width
                    height: parent.height
                    radius: width / 2
                    color: "transparent"
                    border.width: 2
                    border.color: getTextColor()
                    
                    Rectangle {
                        width: 4
                        height: 4
                        radius: 2
                        color: getTextColor()
                        anchors.top: parent.top
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.topMargin: 2
                    }
                    
                    RotationAnimation on rotation {
                        loops: Animation.Infinite
                        from: 0
                        to: 360
                        duration: 1000
                        running: loading
                    }
                }
            }
        }
        
        // Icon (if provided)
        Text {
            font.family: "Material Icons"
            font.pixelSize: iconSize
            text: iconName
            color: getTextColor()
            visible: iconName !== "" && !loading
            anchors.verticalCenter: parent.verticalCenter
        }
        
        // Button text
        Text {
            text: modernButton.text
            font: getTextFont()
            color: getTextColor()
            anchors.verticalCenter: parent.verticalCenter
            visible: modernButton.text !== ""
        }
    }
    
    // Utility functions
    function getSizeHeight() {
        switch(size) {
            case ModernButton.Size.Small: return theme.spacing.buttonHeightSmall
            case ModernButton.Size.Large: return theme.spacing.buttonHeightLarge
            default: return theme.spacing.buttonHeight
        }
    }
    
    function getSizePadding() {
        switch(size) {
            case ModernButton.Size.Small: return theme.spacing.sm
            case ModernButton.Size.Large: return theme.spacing.lg
            default: return theme.spacing.md
        }
    }
    
    function getTextFont() {
        switch(size) {
            case ModernButton.Size.Small: return theme.typography.labelMedium
            case ModernButton.Size.Large: return theme.typography.labelLarge
            default: return theme.typography.labelLarge
        }
    }
    
    function getBackgroundColor() {
        if (!enabled) return theme.colors.surfaceVariant
        
        switch(variant) {
            case ModernButton.Variant.Primary: return theme.colors.primary
            case ModernButton.Variant.Secondary: return theme.colors.surfaceContainer
            case ModernButton.Variant.Outline: return "transparent"
            case ModernButton.Variant.Ghost: return "transparent"
            case ModernButton.Variant.Danger: return theme.colors.error
            default: return theme.colors.primary
        }
    }
    
    function getBorderColor() {
        if (!enabled) return theme.colors.outline
        
        switch(variant) {
            case ModernButton.Variant.Outline: return theme.colors.outline
            default: return "transparent"
        }
    }
    
    function getTextColor() {
        if (!enabled) return theme.colors.surfaceVariantText
        
        switch(variant) {
            case ModernButton.Variant.Primary: return theme.colors.primaryText
            case ModernButton.Variant.Secondary: return theme.colors.surfaceText
            case ModernButton.Variant.Outline: return theme.colors.primary
            case ModernButton.Variant.Ghost: return theme.colors.primary
            case ModernButton.Variant.Danger: return theme.colors.errorText
            default: return theme.colors.primaryText
        }
    }
    
    function getHoverColor() {
        switch(variant) {
            case ModernButton.Variant.Primary: return theme.colors.primaryText
            case ModernButton.Variant.Danger: return theme.colors.errorText
            default: return theme.colors.surfaceText
        }
    }
} 
import QtQuick
import QtQuick.Controls
import "../theme" as ThemePkg

Button {
    id: control
    
    property string type: "default" // Can be "default", "primary", "error"
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : ThemePkg.Theme
    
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
    implicitWidth: Math.max(implicitBackgroundWidth + leftInset + rightInset,
                           implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(implicitBackgroundHeight + topInset + bottomInset,
                           implicitContentHeight + topPadding + bottomPadding)
    
    padding: theme ? theme.spacing.sm : 8
    spacing: theme ? theme.spacing.xs : 4
    
    background: Rectangle {
        implicitWidth: 100
        implicitHeight: theme ? theme.spacing.buttonHeight : 40
        color: {
            if (!control.enabled) return theme ? theme.colors.surfaceVariant : "#f0f0f0"
            switch (control.type) {
                case "primary": return theme ? theme.colors.buttonPrimary : "#6200EA"
                case "error": return theme ? theme.colors.error : "#B3261E"
                default: return "transparent"
            }
        }
        border.color: {
            if (!control.enabled) return theme ? theme.colors.outlineVariant : "#e0e0e0"
            switch (control.type) {
                case "primary": return "transparent"
                case "error": return "transparent"
                default: return theme ? theme.colors.outline : "#79747E"
            }
        }
        border.width: control.type === "default" ? 1 : 0
        radius: theme ? theme.spacing.radiusMd : 8
        
        // Hover effect
        Rectangle {
            anchors.fill: parent
            color: theme ? theme.colors.surfaceText : "#000000"
            opacity: control.hovered ? (control.type === "default" ? 0.05 : 0.1) : 0
            radius: parent.radius
            
            Behavior on opacity {
                NumberAnimation { duration: theme ? theme.spacing.animationFast : 150 }
            }
        }
    }
    
    contentItem: Row {
        spacing: control.spacing
        
        // Icon if provided
        Image {
            source: control.icon.source
            visible: status === Image.Ready
            width: visible ? (theme ? theme.spacing.iconSm : 16) : 0
            height: width
            anchors.verticalCenter: parent.verticalCenter
        }
        
        // Button text
        Text {
            text: control.text
            font: theme ? theme.typography.labelLarge : Qt.font({ pixelSize: 14 })
            color: {
                if (!control.enabled) return theme ? theme.colors.surfaceVariantText : "#757575"
                switch (control.type) {
                    case "primary": return theme ? theme.colors.primaryText : "#FFFFFF"
                    case "error": return theme ? theme.colors.errorText : "#FFFFFF"
                    default: return theme ? theme.colors.surfaceText : "#1C1B1F"
                }
            }
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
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
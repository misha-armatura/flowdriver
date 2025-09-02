import QtQuick
import QtQuick.Controls
import "../theme"

Button {
    id: control
    
    property string type: "default" // "default", "primary", "error"
    
    // Button variants
    enum Variant {
        Primary,
        Secondary, 
        Outline,
        Ghost,
        Danger
    }
    
    property int variant: ModernButton.Variant.Primary
    property string iconName: ""
    property int iconSize: Spacing.iconSm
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
    
    padding: Spacing.sm
    spacing: Spacing.xs
    
    background: Rectangle {
        implicitWidth: 100
        implicitHeight: Spacing.buttonHeight
        color: {
            if (!control.enabled) return Colors.surfaceVariant
            switch (control.type) {
                case "primary": return Colors.buttonPrimary
                case "error": return Colors.error
                default: return "transparent"
            }
        }
        border.color: {
            if (!control.enabled) return Colors.outlineVariant
            switch (control.type) {
                case "primary": return "transparent"
                case "error": return "transparent"
                default: return Colors.outline
            }
        }
        border.width: control.type === "default" ? 1 : 0
        radius: Spacing.radiusMd
        
        // Hover effect
        Rectangle {
            anchors.fill: parent
            color: Colors.surfaceText
            opacity: control.hovered ? (control.type === "default" ? 0.05 : 0.1) : 0
            radius: parent.radius
            
            Behavior on opacity {
                NumberAnimation { duration: Spacing.animationFast }
            }
        }
    }
    
    contentItem: Row {
        spacing: control.spacing
        
        Image {
            source: control.icon.source
            visible: status === Image.Ready
            width: visible ? Spacing.iconSm : 0
            height: width
            anchors.verticalCenter: parent.verticalCenter
        }
        
        Text {
            text: control.text
            font.pixelSize: 14
            font.weight: Font.Medium
            color: {
                if (!control.enabled) return Colors.surfaceVariantText
                switch (control.type) {
                    case "primary": return Colors.primaryText
                    case "error": return Colors.errorText
                    default: return Colors.surfaceText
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
            case ModernButton.Size.Small: return Spacing.buttonHeightSmall
            case ModernButton.Size.Large: return Spacing.buttonHeightLarge
            default: return Spacing.buttonHeight
        }
    }
    
    function getSizePadding() {
        switch(size) {
            case ModernButton.Size.Small: return Spacing.sm
            case ModernButton.Size.Large: return Spacing.lg
            default: return Spacing.md
        }
    }
    
    function getTextFont() {
        switch(size) {
            case ModernButton.Size.Small: return { pixelSize: 12, weight: Font.Medium }
            case ModernButton.Size.Large: return { pixelSize: 16, weight: Font.Medium }
            default: return { pixelSize: 14, weight: Font.Medium }
        }
    }
    
    function getBackgroundColor() {
        if (!enabled) return Colors.surfaceVariant
        
        switch(variant) {
            case ModernButton.Variant.Primary: return Colors.primary
            case ModernButton.Variant.Secondary: return Colors.surfaceContainer
            case ModernButton.Variant.Outline: return "transparent"
            case ModernButton.Variant.Ghost: return "transparent"
            case ModernButton.Variant.Danger: return Colors.error
            default: return Colors.primary
        }
    }
    
    function getBorderColor() {
        if (!enabled) return Colors.outline
        
        switch(variant) {
            case ModernButton.Variant.Outline: return Colors.outline
            default: return "transparent"
        }
    }
    
    function getTextColor() {
        if (!enabled) return Colors.surfaceVariantText
        
        switch(variant) {
            case ModernButton.Variant.Primary: return Colors.primaryText
            case ModernButton.Variant.Secondary: return Colors.surfaceText
            case ModernButton.Variant.Outline: return Colors.primary
            case ModernButton.Variant.Ghost: return Colors.primary
            case ModernButton.Variant.Danger: return Colors.errorText
            default: return Colors.primaryText
        }
    }
    
    function getHoverColor() {
        switch(variant) {
            case ModernButton.Variant.Primary: return Colors.primaryText
            case ModernButton.Variant.Danger: return Colors.errorText
            default: return Colors.surfaceText
        }
    }
} 

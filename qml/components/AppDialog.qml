import QtQuick
import QtQuick.Controls
import "../theme" as ThemePkg

Dialog {
    id: root
    
    // Get theme from parent or use singleton
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : ThemePkg.Theme
    
    // Dialog variants
    enum Variant {
        Modal,         // Full modal dialog
        Sheet,         // Bottom sheet style
        Sidebar,       // Side panel
        Popover        // Small popover
    }
    
    enum Size {
        Small,
        Medium,
        Large,
        FullScreen
    }
    
    // Public properties
    property int variant: AppDialog.Variant.Modal
    property int size: AppDialog.Size.Medium
    property string emoji: ""               // Header emoji
    property string dialogTitle: ""         // Dialog title
    property string dialogSubtitle: ""      // Dialog subtitle
    property bool showCloseButton: true     // Show close button
    property alias contentComponent: contentLoader.sourceComponent
    property alias footerComponent: footerLoader.sourceComponent
    
    // Signals
    signal closeRequested()
    signal accepted()
    signal rejected()
    
    // Dialog configuration
    modal: variant === AppDialog.Variant.Modal
    closePolicy: Popup.CloseOnEscape | (variant === AppDialog.Variant.Modal ? Popup.CloseOnPressOutside : Popup.NoAutoClose)
    
    // Positioning and sizing
    x: getDialogX()
    y: getDialogY()
    width: getDialogWidth()
    height: getDialogHeight()
    
    // Remove default background
    background: null
    
    // Custom background with shadow
    Rectangle {
        id: dialogBackground
        anchors.fill: parent
        color: theme.colors.surface
        radius: getRadius()
        border.width: 1
        border.color: theme.colors.outlineVariant
        
        // Shadow effect (simplified for compatibility)
        Rectangle {
            anchors.fill: parent
            anchors.topMargin: getElevation()
            anchors.leftMargin: Math.max(1, getElevation() / 4)
            radius: parent.radius
            color: "#30000000"
            z: -1
        }
    }
    
    // Dialog content
    contentItem: Column {
        spacing: 0
        
        // Header section
        Rectangle {
            width: parent.width
            height: visible ? getHeaderHeight() : 0
            color: "transparent"
            visible: emoji !== "" || dialogTitle !== "" || dialogSubtitle !== "" || showCloseButton
            
            Row {
                anchors.fill: parent
                anchors.margins: theme.spacing.md
                spacing: theme.spacing.sm
                
                // Header content (emoji + title + subtitle)
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - (showCloseButton ? closeButton.width + theme.spacing.sm : 0)
                    spacing: 2
                    
                    Row {
                        spacing: theme.spacing.sm
                        anchors.left: parent.left
                        
                        // Emoji
                        Text {
                            text: emoji
                            font.pixelSize: getTitleFontSize() + 4
                            anchors.verticalCenter: titleText.verticalCenter
                            visible: emoji !== ""
                        }
                        
                        // Title
                        Text {
                            id: titleText
                            text: dialogTitle
                            font: getTitleFont()
                            color: theme.colors.surfaceText
                            visible: dialogTitle !== ""
                            elide: Text.ElideRight
                            width: parent.parent.width - (emoji !== "" ? (font.pixelSize + theme.spacing.sm) : 0)
                        }
                    }
                    
                    // Subtitle
                    Text {
                        text: dialogSubtitle
                        font: theme.typography.bodyMedium
                        color: theme.colors.surfaceVariantText
                        visible: dialogSubtitle !== ""
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }
                
                // Close button
                Item {
                    id: closeButton
                    width: visible ? 32 : 0
                    height: 32
                    anchors.verticalCenter: parent.verticalCenter
                    visible: showCloseButton
                    
                    Rectangle {
                        anchors.centerIn: parent
                        width: 28
                        height: 28
                        radius: 14
                        color: closeButtonArea.pressed ? theme.colors.surfaceVariant : 
                               (closeButtonArea.containsMouse ? theme.colors.surfaceContainer : "transparent")
                        
                        Text {
                            anchors.centerIn: parent
                            text: "✕"
                            font.pixelSize: 12
                            color: theme.colors.surfaceVariantText
                        }
                        
                        Behavior on color {
                            ColorAnimation { duration: theme.spacing.animationFast }
                        }
                    }
                    
                    MouseArea {
                        id: closeButtonArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.closeRequested()
                            root.close()
                        }
                    }
                }
            }
            
            // Header separator
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: theme.colors.outlineVariant
                visible: contentLoader.sourceComponent !== null
            }
        }
        
        // Content section
        Loader {
            id: contentLoader
            width: parent.width
            
            property int contentPadding: theme.spacing.md
            property var dialogTheme: root.theme
        }
        
        // Footer section
        Loader {
            id: footerLoader
            width: parent.width
            visible: sourceComponent !== null
            
            property int footerPadding: theme.spacing.md
            property var dialogTheme: root.theme
            
            // Footer separator
            Rectangle {
                anchors.top: parent.top
                width: parent.width
                height: 1
                color: theme.colors.outlineVariant
                visible: parent.visible && contentLoader.sourceComponent !== null
            }
        }
    }
    
    // Enter animation
    enter: Transition {
        ParallelAnimation {
            NumberAnimation { 
                property: "opacity" 
                from: 0 
                to: 1 
                duration: theme.spacing.animationMedium
            }
            NumberAnimation { 
                property: "scale" 
                from: variant === AppDialog.Variant.Sheet ? 1 : 0.9
                to: 1 
                duration: theme.spacing.animationMedium
                easing.type: Easing.OutCubic 
            }
            NumberAnimation { 
                property: "y" 
                from: variant === AppDialog.Variant.Sheet ? root.parent.height : getDialogY() + 20
                to: getDialogY()
                duration: theme.spacing.animationMedium
                easing.type: Easing.OutCubic 
            }
        }
    }
    
    // Exit animation  
    exit: Transition {
        ParallelAnimation {
            NumberAnimation { 
                property: "opacity" 
                from: 1 
                to: 0 
                duration: theme.spacing.animationFast
            }
            NumberAnimation { 
                property: "scale" 
                from: 1 
                to: variant === AppDialog.Variant.Sheet ? 1 : 0.95
                duration: theme.spacing.animationFast
                easing.type: Easing.InCubic 
            }
            NumberAnimation { 
                property: "y" 
                from: getDialogY()
                to: variant === AppDialog.Variant.Sheet ? root.parent.height : getDialogY() - 10
                duration: theme.spacing.animationFast
                easing.type: Easing.InCubic 
            }
        }
    }
    
    // Utility functions
    function getDialogX() {
        if (!parent) return 0
        
        switch(variant) {
            case AppDialog.Variant.Sidebar:
                return 0
            case AppDialog.Variant.Sheet:
                return 0
            default:
                return (parent.width - getDialogWidth()) / 2
        }
    }
    
    function getDialogY() {
        if (!parent) return 0
        
        switch(variant) {
            case AppDialog.Variant.Sheet:
                return parent.height - getDialogHeight()
            case AppDialog.Variant.Sidebar:
                return 0
            default:
                return (parent.height - getDialogHeight()) / 2
        }
    }
    
    function getDialogWidth() {
        if (!parent) return 400
        
        switch(variant) {
            case AppDialog.Variant.Sheet:
                return parent.width
            case AppDialog.Variant.Sidebar:
                return Math.min(400, parent.width * 0.8)
            default:
                switch(size) {
                    case AppDialog.Size.Small: return Math.min(320, parent.width * 0.9)
                    case AppDialog.Size.Large: return Math.min(800, parent.width * 0.9)
                    case AppDialog.Size.FullScreen: return parent.width
                    default: return Math.min(500, parent.width * 0.9)
                }
        }
    }
    
    function getDialogHeight() {
        if (!parent) return 300
        
        switch(variant) {
            case AppDialog.Variant.Popover:
                return Math.min(200, parent.height * 0.4)
            case AppDialog.Variant.Sidebar:
                return parent.height
            default:
                switch(size) {
                    case AppDialog.Size.Small: return Math.min(250, parent.height * 0.6)
                    case AppDialog.Size.Large: return Math.min(700, parent.height * 0.9)
                    case AppDialog.Size.FullScreen: return parent.height
                    default: return Math.min(400, parent.height * 0.8)
                }
        }
    }
    
    function getRadius() {
        if (variant === AppDialog.Variant.FullScreen || size === AppDialog.Size.FullScreen) {
            return 0
        }
        
        switch(size) {
            case AppDialog.Size.Small: return theme.spacing.radiusMd
            case AppDialog.Size.Large: return theme.spacing.radiusXl
            default: return theme.spacing.radiusLg
        }
    }
    
    function getElevation() {
        switch(variant) {
            case AppDialog.Variant.Popover: return 8
            case AppDialog.Variant.Sheet: return 16
            case AppDialog.Variant.Sidebar: return 12
            default: return 24
        }
    }
    
    function getHeaderHeight() {
        var titleHeight = getTitleFontSize()
        var subtitleHeight = dialogSubtitle !== "" ? 16 : 0
        return titleHeight + subtitleHeight + theme.spacing.md * 2 + 4
    }
    
    function getTitleFont() {
        switch(size) {
            case AppDialog.Size.Small: return theme.typography.titleMedium
            case AppDialog.Size.Large: return theme.typography.headlineSmall
            default: return theme.typography.titleLarge
        }
    }
    
    function getTitleFontSize() {
        switch(size) {
            case AppDialog.Size.Small: return 16
            case AppDialog.Size.Large: return 24
            default: return 20
        }
    }
}
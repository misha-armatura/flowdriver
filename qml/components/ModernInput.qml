import QtQuick
import QtQuick.Controls
import "../theme" as ThemePkg

Item {
    id: modernInput
    
    // Get theme from parent or fallback to Theme singleton
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : ThemePkg.Theme
    
    // Public properties
    property alias text: textField.text
    property alias placeholderText: textField.placeholderText
    property string label: ""
    property string helperText: ""
    property string errorText: ""
    property bool hasError: errorText !== ""
    property bool required: false
    property alias readOnly: textField.readOnly
    property alias validator: textField.validator
    property alias inputMethodHints: textField.inputMethodHints
    property alias echoMode: textField.echoMode
    property string iconName: ""
    property string suffixIconName: ""
    
    // Size variants
    enum Size {
        Small,
        Medium,
        Large
    }
    property int size: ModernInput.Size.Medium
    
    // States
    property bool focused: textField.activeFocus
    property bool hasContent: textField.text.length > 0
    property bool isFloating: focused || hasContent
    
    // Signals
    signal accepted()
    signal editingFinished()
    
    implicitWidth: 200
    implicitHeight: getSizeHeight() + (helperVisible ? theme.spacing.lg : 0)
    
    readonly property bool helperVisible: helperText !== "" || errorText !== ""
    readonly property int fieldHeight: getSizeHeight()
    
    // Background container
    Rectangle {
        id: container
        anchors.top: parent.top
        anchors.topMargin: label !== "" ? theme.spacing.sm : 0
        width: parent.width
        height: fieldHeight
        radius: theme.spacing.radiusMd
        color: getBackgroundColor()
        border.width: getBorderWidth()
        border.color: getBorderColor()
        
        Behavior on border.color {
            ColorAnimation { duration: theme.spacing.animationFast }
        }
        
        Behavior on color {
            ColorAnimation { duration: theme.spacing.animationFast }
        }
        
        // Prefix icon
        Text {
            id: prefixIcon
            anchors.left: parent.left
            anchors.leftMargin: theme.spacing.md
            anchors.verticalCenter: parent.verticalCenter
            font.family: "Material Icons"
            font.pixelSize: theme.spacing.iconSm
            text: iconName
            color: getIconColor()
            visible: iconName !== ""
        }
        
        // Text field
        TextField {
            id: textField
            anchors.left: prefixIcon.visible ? prefixIcon.right : parent.left
            anchors.right: suffixIcon.visible ? suffixIcon.left : parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: prefixIcon.visible ? theme.spacing.xs : theme.spacing.md
            anchors.rightMargin: suffixIcon.visible ? theme.spacing.xs : theme.spacing.md
            
            font: getTextFont()
            color: getTextColor()
            placeholderTextColor: getPlaceholderColor()
            selectByMouse: true
            selectionColor: theme.colors.primary
            selectedTextColor: theme.colors.primaryText
            
            background: null // Remove default background
            
            onAccepted: modernInput.accepted()
            onEditingFinished: modernInput.editingFinished()
        }
        
        // Suffix icon
        Text {
            id: suffixIcon
            anchors.right: parent.right
            anchors.rightMargin: theme.spacing.md
            anchors.verticalCenter: parent.verticalCenter
            font.family: "Material Icons"
            font.pixelSize: theme.spacing.iconSm
            text: suffixIconName
            color: getIconColor()
            visible: suffixIconName !== ""
        }
    }
    
    // Floating label
    Text {
        id: floatingLabel
        text: label + (required ? " *" : "")
        font: getLabelFont()
        color: getLabelColor()
        visible: label !== ""
        
        // Positioning
        property real normalY: container.y + (container.height - height) / 2
        property real floatingY: 0
        property real normalX: theme.spacing.md + (prefixIcon.visible ? prefixIcon.width + theme.spacing.xs : 0)
        property real floatingX: 0
        
        x: isFloating ? floatingX : normalX
        y: isFloating ? floatingY : normalY
        
        Behavior on x {
            NumberAnimation { duration: theme.spacing.animationFast; easing.type: Easing.OutCubic }
        }
        
        Behavior on y {
            NumberAnimation { duration: theme.spacing.animationFast; easing.type: Easing.OutCubic }
        }
        
        Behavior on color {
            ColorAnimation { duration: theme.spacing.animationFast }
        }
        
        // Background for floating state
        Rectangle {
            anchors.centerIn: parent
            width: parent.width + theme.spacing.xs
            height: parent.height
            color: theme.colors.background
            visible: isFloating
            z: -1
        }
    }
    
    // Focus indicator
    Rectangle {
        anchors.bottom: container.bottom
        width: parent.width
        height: 2
        color: theme.colors.primary
        opacity: focused ? 1 : 0
        scale: focused ? 1 : 0
        
        Behavior on opacity {
            NumberAnimation { duration: theme.spacing.animationFast }
        }
        
        Behavior on scale {
            NumberAnimation { duration: theme.spacing.animationFast; easing.type: Easing.OutCubic }
        }
    }
    
    // Helper/Error text
    Text {
        id: helperLabel
        anchors.top: container.bottom
        anchors.topMargin: theme.spacing.xs
        anchors.left: parent.left
        anchors.leftMargin: theme.spacing.md
        anchors.right: parent.right
        anchors.rightMargin: theme.spacing.md
        
        text: hasError ? errorText : helperText
        font: theme.typography.bodySmall
        color: hasError ? theme.colors.error : theme.colors.surfaceVariantText
        visible: helperVisible
        wrapMode: Text.WordWrap
        
        Behavior on color {
            ColorAnimation { duration: theme.spacing.animationFast }
        }
    }
    
    // Utility functions
    function getSizeHeight() {
        var small = theme.spacing.inputHeightSmall || 32
        var large = theme.spacing.inputHeightLarge || 48
        var medium = theme.spacing.inputHeight || 40
        
        switch(size) {
            case ModernInput.Size.Small: return small
            case ModernInput.Size.Large: return large
            default: return medium
        }
    }
    
    function getTextFont() {
        switch(size) {
            case ModernInput.Size.Small: return theme.typography.bodySmall
            case ModernInput.Size.Large: return theme.typography.bodyLarge
            default: return theme.typography.bodyMedium
        }
    }
    
    function getLabelFont() {
        if (isFloating) {
            return theme.typography.labelMedium
        }
        return getTextFont()
    }
    
    function getBackgroundColor() {
        if (hasError) return theme.colors.errorContainer
        if (focused) return theme.colors.surface
        return theme.colors.inputBackground
    }
    
    function getBorderColor() {
        if (hasError) return theme.colors.error
        if (focused) return theme.colors.primary
        return theme.colors.inputBorder
    }
    
    function getBorderWidth() {
        return focused || hasError ? 2 : 1
    }
    
    function getTextColor() {
        if (!textField.enabled) return theme.colors.surfaceVariantText
        return theme.colors.inputText
    }
    
    function getPlaceholderColor() {
        return theme.colors.inputPlaceholder
    }
    
    function getLabelColor() {
        if (hasError) return theme.colors.error
        if (focused) return theme.colors.primary
        return theme.colors.surfaceVariantText
    }
    
    function getIconColor() {
        if (hasError) return theme.colors.error
        if (focused) return theme.colors.primary
        return theme.colors.surfaceVariantText
    }
    
    function focusField() {
        textField.forceActiveFocus()
    }
    
    function clearText() {
        textField.clear()
    }
} 
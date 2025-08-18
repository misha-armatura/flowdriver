import QtQuick
import QtQuick.Controls
import "../theme" as ThemePkg

Item {
    id: root
    
    // Get theme from parent or use singleton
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
    property string emoji: ""               // Leading emoji
    property string trailingEmoji: ""       // Trailing emoji
    property string iconName: ""            // Leading icon
    property string trailingIconName: ""    // Trailing icon
    property bool clearable: false          // Show clear button
    
    // Size variants
    enum Size {
        Small,
        Medium,
        Large
    }
    property int size: AppTextField.Size.Medium
    
    // Style variants
    enum Variant {
        Filled,        // White background with border
        Outlined,      // Transparent with thick border
        Underlined     // Minimal with bottom border only
    }
    property int variant: AppTextField.Variant.Filled
    
    // States
    property bool focused: textField.activeFocus
    property bool hasContent: textField.text.length > 0
    property bool isFloating: focused || hasContent || placeholderText === ""
    
    // Signals
    signal accepted()
    signal editingFinished()
    signal clearClicked()
    
    // Layout
    implicitWidth: 250
    implicitHeight: getFieldHeight() + (label !== "" ? theme.spacing.lg : 0) + (helperVisible ? theme.spacing.lg : 0)
    
    readonly property bool helperVisible: helperText !== "" || errorText !== ""
    readonly property int fieldHeight: getFieldHeight()
    
    // Background container
    Rectangle {
        id: container
        anchors.top: parent.top
        anchors.topMargin: label !== "" ? theme.spacing.lg : 0
        width: parent.width
        height: fieldHeight
        radius: getRadius()
        color: getBackgroundColor()
        border.width: getBorderWidth()
        border.color: getBorderColor()
        
        // Smooth transitions
        Behavior on border.color {
            ColorAnimation { duration: theme.spacing.animationFast }
        }
        
        Behavior on color {
            ColorAnimation { duration: theme.spacing.animationFast }
        }
        
        Behavior on border.width {
            NumberAnimation { duration: theme.spacing.animationFast }
        }
        
        // Leading emoji or icon
        Item {
            id: leadingElement
            anchors.left: parent.left
            anchors.leftMargin: theme.spacing.md
            anchors.verticalCenter: parent.verticalCenter
            width: visible ? (emoji !== "" ? emojiText.width : iconText.width) : 0
            height: theme.spacing.iconMd
            visible: emoji !== "" || iconName !== ""
            
            Text {
                id: emojiText
                text: emoji
                font.pixelSize: getIconSize()
                anchors.centerIn: parent
                visible: emoji !== ""
            }
            
            Text {
                id: iconText
                text: iconName
                font.family: "SF Symbols"
                font.pixelSize: getIconSize()
                color: getIconColor()
                anchors.centerIn: parent
                visible: iconName !== "" && emoji === ""
            }
        }
        
        // Text field
        TextField {
            id: textField
            anchors.left: leadingElement.visible ? leadingElement.right : parent.left
            anchors.right: trailingContainer.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: leadingElement.visible ? theme.spacing.xs : theme.spacing.md
            anchors.rightMargin: theme.spacing.xs
            
            font: getTextFont()
            color: getTextColor()
            placeholderTextColor: getPlaceholderColor()
            selectByMouse: true
            selectionColor: theme.colors.primary
            selectedTextColor: theme.colors.primaryText
            
            background: null // Remove default background
            
            onAccepted: root.accepted()
            onEditingFinished: root.editingFinished()
        }
        
        // Trailing elements container
        Row {
            id: trailingContainer
            anchors.right: parent.right
            anchors.rightMargin: theme.spacing.md
            anchors.verticalCenter: parent.verticalCenter
            spacing: theme.spacing.xs
            
            // Clear button
            Item {
                width: visible ? theme.spacing.iconMd : 0
                height: theme.spacing.iconMd
                visible: clearable && hasContent && !readOnly
                
                Rectangle {
                    anchors.centerIn: parent
                    width: theme.spacing.iconSm + 4
                    height: theme.spacing.iconSm + 4
                    radius: (theme.spacing.iconSm + 4) / 2
                    color: theme.colors.surfaceVariant
                    opacity: clearMouseArea.pressed ? 0.7 : (clearMouseArea.containsMouse ? 1.0 : 0.6)
                    
                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        font.pixelSize: 10
                        color: theme.colors.surfaceVariantText
                    }
                    
                    MouseArea {
                        id: clearMouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            textField.clear()
                            root.clearClicked()
                        }
                    }
                    
                    Behavior on opacity {
                        NumberAnimation { duration: theme.spacing.animationFast }
                    }
                }
            }
            
            // Trailing emoji or icon
            Item {
                width: visible ? (trailingEmoji !== "" ? trailingEmojiText.width : trailingIconText.width) : 0
                height: theme.spacing.iconMd
                visible: trailingEmoji !== "" || trailingIconName !== ""
                
                Text {
                    id: trailingEmojiText
                    text: trailingEmoji
                    font.pixelSize: getIconSize()
                    anchors.centerIn: parent
                    visible: trailingEmoji !== ""
                }
                
                Text {
                    id: trailingIconText
                    text: trailingIconName
                    font.family: "SF Symbols"
                    font.pixelSize: getIconSize()
                    color: getIconColor()
                    anchors.centerIn: parent
                    visible: trailingIconName !== "" && trailingEmoji === ""
                }
            }
        }
        
        // Underline for underlined variant
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: variant === AppTextField.Variant.Underlined ? getBorderWidth() : 0
            color: getBorderColor()
            visible: variant === AppTextField.Variant.Underlined
            
            Behavior on color {
                ColorAnimation { duration: theme.spacing.animationFast }
            }
        }
    }
    
    // Floating label
    Text {
        id: floatingLabel
        text: label + (required ? " *" : "")
        font: getLabelFont()
        color: getLabelColor()
        visible: label !== ""
        
        // Smooth label animation
        property real normalY: container.y + (container.height - height) / 2
        property real floatingY: container.y - height - theme.spacing.xs
        property real normalX: theme.spacing.md + (leadingElement.visible ? leadingElement.width + theme.spacing.xs : 0)
        property real floatingX: theme.spacing.xs
        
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
            visible: isFloating && variant !== AppTextField.Variant.Underlined
            z: -1
            radius: 2
        }
    }
    
    // Focus indicator
    Rectangle {
        anchors.bottom: container.bottom
        anchors.horizontalCenter: container.horizontalCenter
        width: focused ? container.width : 0
        height: 2
        color: theme.colors.primary
        visible: variant === AppTextField.Variant.Filled && focused
        radius: 1
        
        Behavior on width {
            NumberAnimation { duration: theme.spacing.animationFast; easing.type: Easing.OutCubic }
        }
    }
    
    // Helper/Error text
    Text {
        id: helperLabel
        anchors.top: container.bottom
        anchors.topMargin: theme.spacing.xs
        anchors.left: parent.left
        anchors.leftMargin: theme.spacing.xs
        anchors.right: parent.right
        anchors.rightMargin: theme.spacing.xs
        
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
    function getFieldHeight() {
        switch(size) {
            case AppTextField.Size.Small: return 36
            case AppTextField.Size.Large: return 52
            default: return 44
        }
    }
    
    function getRadius() {
        if (variant === AppTextField.Variant.Underlined) return 0
        
        switch(size) {
            case AppTextField.Size.Small: return theme.spacing.radiusSm
            case AppTextField.Size.Large: return theme.spacing.radiusLg
            default: return theme.spacing.radiusMd
        }
    }
    
    function getTextFont() {
        switch(size) {
            case AppTextField.Size.Small: return theme.typography.bodySmall
            case AppTextField.Size.Large: return theme.typography.bodyLarge
            default: return theme.typography.bodyMedium
        }
    }
    
    function getLabelFont() {
        if (isFloating) {
            return theme.typography.labelMedium
        }
        return getTextFont()
    }
    
    function getIconSize() {
        switch(size) {
            case AppTextField.Size.Small: return 16
            case AppTextField.Size.Large: return 20
            default: return 18
        }
    }
    
    function getBackgroundColor() {
        if (variant === AppTextField.Variant.Underlined) return "transparent"
        if (hasError) return theme.colors.errorContainer
        if (variant === AppTextField.Variant.Outlined) return "transparent"
        return theme.colors.inputBackground
    }
    
    function getBorderColor() {
        if (hasError) return theme.colors.error
        if (focused) return theme.colors.primary
        if (variant === AppTextField.Variant.Outlined) return theme.colors.outline
        return theme.colors.inputBorder
    }
    
    function getBorderWidth() {
        if (variant === AppTextField.Variant.Underlined) return 2
        if (variant === AppTextField.Variant.Outlined) return focused || hasError ? 2 : 1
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
    
    // Public methods
    function focusField() {
        textField.forceActiveFocus()
    }
    
    function clearText() {
        textField.clear()
    }
}
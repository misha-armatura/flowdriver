import QtQuick
import QtQuick.Controls
import "../theme"

Item {
    id: modernInput
    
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
    implicitHeight: getSizeHeight() + (helperVisible ? Spacing.lg : 0)
    
    readonly property bool helperVisible: helperText !== "" || errorText !== ""
    readonly property int fieldHeight: getSizeHeight()
    
    // Background container
    Rectangle {
        id: container
        anchors.top: parent.top
        anchors.topMargin: label !== "" ? Spacing.sm : 0
        width: parent.width
        height: fieldHeight
        radius: Spacing.radiusMd
        color: getBackgroundColor()
        border.width: getBorderWidth()
        border.color: getBorderColor()
        
        Behavior on border.color {
            ColorAnimation { duration: Spacing.animationFast }
        }
        
        Behavior on color {
            ColorAnimation { duration: Spacing.animationFast }
        }
        
        // Prefix icon
        Text {
            id: prefixIcon
            anchors.left: parent.left
            anchors.leftMargin: Spacing.md
            anchors.verticalCenter: parent.verticalCenter
            font.family: "Material Icons"
            font.pixelSize: Spacing.iconSm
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
            anchors.leftMargin: prefixIcon.visible ? Spacing.xs : Spacing.md
            anchors.rightMargin: suffixIcon.visible ? Spacing.xs : Spacing.md
            
            font: getTextFont()
            color: getTextColor()
            placeholderTextColor: getPlaceholderColor()
            selectByMouse: true
            selectionColor: Colors.primary
            selectedTextColor: Colors.primaryText
            
            background: null // Remove default background
            
            onAccepted: modernInput.accepted()
            onEditingFinished: modernInput.editingFinished()
        }
        
        // Suffix icon
        Text {
            id: suffixIcon
            anchors.right: parent.right
            anchors.rightMargin: Spacing.md
            anchors.verticalCenter: parent.verticalCenter
            font.family: "Material Icons"
            font.pixelSize: Spacing.iconSm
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
        
        property real normalY: container.y + (container.height - height) / 2
        property real floatingY: 0
        property real normalX: Spacing.md + (prefixIcon.visible ? prefixIcon.width + Spacing.xs : 0)
        property real floatingX: 0
        
        x: isFloating ? floatingX : normalX
        y: isFloating ? floatingY : normalY
        
        Behavior on x {
            NumberAnimation { duration: Spacing.animationFast; easing.type: Easing.OutCubic }
        }
        
        Behavior on y {
            NumberAnimation { duration: Spacing.animationFast; easing.type: Easing.OutCubic }
        }
        
        Behavior on color {
            ColorAnimation { duration: Spacing.animationFast }
        }
        
        // Background for floating state
        Rectangle {
            anchors.centerIn: parent
            width: parent.width + Spacing.xs
            height: parent.height
            color: Colors.background
            visible: isFloating
            z: -1
        }
    }
    
    // Focus indicator
    Rectangle {
        anchors.bottom: container.bottom
        width: parent.width
        height: 2
        color: Colors.primary
        opacity: focused ? 1 : 0
        scale: focused ? 1 : 0
        
        Behavior on opacity {
            NumberAnimation { duration: Spacing.animationFast }
        }
        
        Behavior on scale {
            NumberAnimation { duration: Spacing.animationFast; easing.type: Easing.OutCubic }
        }
    }
    
    // Helper/Error text
    Text {
        id: helperLabel
        anchors.top: container.bottom
        anchors.topMargin: Spacing.xs
        anchors.left: parent.left
        anchors.leftMargin: Spacing.md
        anchors.right: parent.right
        anchors.rightMargin: Spacing.md
        
        text: hasError ? errorText : helperText
        font.pixelSize: 12
        color: hasError ? Colors.error : Colors.surfaceVariantText
        visible: helperVisible
        wrapMode: Text.WordWrap
        
        Behavior on color {
            ColorAnimation { duration: Spacing.animationFast }
        }
    }
    
    // Utility functions
    function getSizeHeight() {
        var small = Spacing.inputHeightSmall || 32
        var large = Spacing.inputHeightLarge || 48
        var medium = Spacing.inputHeight || 40
        
        switch(size) {
            case ModernInput.Size.Small: return small
            case ModernInput.Size.Large: return large
            default: return medium
        }
    }
    
    function getTextFont() {
        switch(size) {
            case ModernInput.Size.Small: return { pixelSize: 12 }
            case ModernInput.Size.Large: return { pixelSize: 16 }
            default: return { pixelSize: 14 }
        }
    }
    
    function getLabelFont() {
        if (isFloating) {
            return { pixelSize: 12, weight: Font.Medium }
        }
        return getTextFont()
    }
    
    function getBackgroundColor() {
        if (hasError) return Colors.errorContainer
        if (focused) return Colors.surface
        return Colors.inputBackground
    }
    
    function getBorderColor() {
        if (hasError) return Colors.error
        if (focused) return Colors.primary
        return Colors.inputBorder
    }
    
    function getBorderWidth() {
        return focused || hasError ? 2 : 1
    }
    
    function getTextColor() {
        if (!textField.enabled) return Colors.surfaceVariantText
        return Colors.inputText
    }
    
    function getPlaceholderColor() {
        return Colors.inputPlaceholder
    }
    
    function getLabelColor() {
        if (hasError) return Colors.error
        if (focused) return Colors.primary
        return Colors.surfaceVariantText
    }
    
    function getIconColor() {
        if (hasError) return Colors.error
        if (focused) return Colors.primary
        return Colors.surfaceVariantText
    }
    
    function focusField() {
        textField.forceActiveFocus()
    }
    
    function clearText() {
        textField.clear()
    }
} 

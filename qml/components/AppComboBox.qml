import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../theme" as ThemePkg

Item {
    id: root
    
    // Get theme from parent or use singleton
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : ThemePkg.Theme
    
    // Public properties
    property alias model: comboBox.model
    property alias currentIndex: comboBox.currentIndex
    property alias currentText: comboBox.currentText
    property alias currentValue: comboBox.currentValue
    property string label: ""
    property string placeholderText: "Select an option"
    property string emoji: ""               // Leading emoji
    property string iconName: ""            // Leading icon
    property bool required: false
    property alias enabled: comboBox.enabled
    
    // Size variants
    enum Size {
        Small,
        Medium,
        Large
    }
    property int size: AppComboBox.Size.Medium
    
    // Signals
    signal activated(int index)
    
    // Layout
    implicitWidth: 200
    implicitHeight: getFieldHeight() + (label !== "" ? theme.spacing.lg : 0)
    
    readonly property int fieldHeight: getFieldHeight()
    readonly property bool hasSelection: currentIndex >= 0
    
    // Label
    Text {
        id: labelText
        text: label + (required ? " *" : "")
        font: theme.typography.labelMedium
        color: theme.colors.surfaceVariantText
        visible: label !== ""
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.leftMargin: theme.spacing.xs
    }
    
    // Combo box
    ComboBox {
        id: comboBox
        anchors.top: label !== "" ? labelText.bottom : parent.top
        anchors.topMargin: label !== "" ? theme.spacing.xs : 0
        width: parent.width
        height: fieldHeight
        
        font: getTextFont()
        
        onActivated: function(index) {
            root.activated(index)
        }
        
        // Custom background
        background: Rectangle {
            id: backgroundRect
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
            
            // Hover effect
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: theme.colors.surfaceText
                opacity: comboBox.hovered ? 0.04 : 0
                
                Behavior on opacity {
                    NumberAnimation { duration: theme.spacing.animationFast }
                }
            }
            
            // Focus ring
            Rectangle {
                anchors.fill: parent
                anchors.margins: -2
                radius: parent.radius + 2
                color: "transparent"
                border.width: comboBox.activeFocus ? 2 : 0
                border.color: theme.colors.primary
                opacity: comboBox.activeFocus ? 0.6 : 0
                
                Behavior on opacity {
                    NumberAnimation { duration: theme.spacing.animationFast }
                }
            }
        }
        
        // Custom content item
        contentItem: Row {
            leftPadding: theme.spacing.md
            rightPadding: theme.spacing.md
            spacing: theme.spacing.sm
            
            // Leading emoji or icon
            Item {
                width: visible ? (emoji !== "" ? emojiText.width : iconText.width) : 0
                height: parent.height
                visible: emoji !== "" || iconName !== ""
                anchors.verticalCenter: parent.verticalCenter
                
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
            
            // Selected text
            Text {
                text: hasSelection ? comboBox.displayText : placeholderText
                font: comboBox.font
                color: hasSelection ? getTextColor() : getPlaceholderColor()
                verticalAlignment: Text.AlignVCenter
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - (emoji !== "" || iconName !== "" ? getIconSize() + theme.spacing.sm : 0) - dropdownIcon.width - theme.spacing.lg
                elide: Text.ElideRight
                
                Behavior on color {
                    ColorAnimation { duration: theme.spacing.animationFast }
                }
            }
            
            Item { Layout.fillWidth: true }
            
            // Dropdown arrow
            Text {
                id: dropdownIcon
                text: comboBox.popup.visible ? "▲" : "▼"
                font.pixelSize: 12
                color: getIconColor()
                anchors.verticalCenter: parent.verticalCenter
                
                Behavior on color {
                    ColorAnimation { duration: theme.spacing.animationFast }
                }
                
                transform: Rotation {
                    origin.x: dropdownIcon.width / 2
                    origin.y: dropdownIcon.height / 2
                    angle: comboBox.popup.visible ? 180 : 0
                    
                    Behavior on angle {
                        NumberAnimation { duration: theme.spacing.animationFast; easing.type: Easing.OutCubic }
                    }
                }
            }
        }
        
        // Custom popup
        popup: Popup {
            id: popupItem
            y: comboBox.height + 4
            width: comboBox.width
            height: Math.min(contentItem.implicitHeight + topPadding + bottomPadding, 
                           root.Window.height - y - theme.spacing.xl)
            
            topPadding: theme.spacing.xs
            bottomPadding: theme.spacing.xs
            
            background: Rectangle {
                color: theme.colors.surface
                radius: getRadius()
                border.width: 1
                border.color: theme.colors.outline
                
                // Shadow effect (simplified for compatibility)
                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: 4
                    anchors.leftMargin: 1
                    radius: parent.radius
                    color: "#20000000"
                    z: -1
                }
            }
            
            contentItem: ListView {
                clip: true
                implicitHeight: contentHeight
                model: comboBox.delegateModel
                currentIndex: comboBox.highlightedIndex
                
                ScrollIndicator.vertical: ScrollIndicator {}
                
                delegate: ItemDelegate {
                    width: ListView.view.width
                    height: getItemHeight()
                    
                    required property var model
                    required property int index
                    
                    background: Rectangle {
                        color: parent.hovered ? theme.colors.surfaceContainer : "transparent"
                        radius: theme.spacing.radiusSm
                        
                        Rectangle {
                            anchors.left: parent.left
                            anchors.leftMargin: theme.spacing.xs
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: parent.height * 0.6
                            radius: 2
                            color: theme.colors.primary
                            visible: index === comboBox.currentIndex
                        }
                        
                        Behavior on color {
                            ColorAnimation { duration: theme.spacing.animationFast }
                        }
                    }
                    
                    contentItem: Row {
                        leftPadding: theme.spacing.md
                        rightPadding: theme.spacing.md
                        spacing: theme.spacing.sm
                        
                        // Item emoji (if model provides it)
                        Text {
                            text: model.emoji || ""
                            font.pixelSize: getIconSize()
                            anchors.verticalCenter: parent.verticalCenter
                            visible: text !== ""
                        }
                        
                        // Item text
                        Text {
                            text: model[comboBox.textRole] || model.text || model.toString()
                            font: getTextFont()
                            color: theme.colors.surfaceText
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            width: parent.width - (model.emoji ? getIconSize() + theme.spacing.sm : 0) - theme.spacing.lg
                        }
                    }
                    
                    onClicked: {
                        comboBox.currentIndex = index
                        comboBox.popup.close()
                    }
                }
            }
            
            // Popup animation
            enter: Transition {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: theme.spacing.animationFast }
                NumberAnimation { property: "scale"; from: 0.95; to: 1; duration: theme.spacing.animationFast; easing.type: Easing.OutCubic }
            }
            
            exit: Transition {
                NumberAnimation { property: "opacity"; from: 1; to: 0; duration: theme.spacing.animationFast }
                NumberAnimation { property: "scale"; from: 1; to: 0.95; duration: theme.spacing.animationFast; easing.type: Easing.InCubic }
            }
        }
    }
    
    // Utility functions
    function getFieldHeight() {
        switch(size) {
            case AppComboBox.Size.Small: return 36
            case AppComboBox.Size.Large: return 52
            default: return 44
        }
    }
    
    function getItemHeight() {
        switch(size) {
            case AppComboBox.Size.Small: return 32
            case AppComboBox.Size.Large: return 48
            default: return 40
        }
    }
    
    function getRadius() {
        switch(size) {
            case AppComboBox.Size.Small: return theme.spacing.radiusSm
            case AppComboBox.Size.Large: return theme.spacing.radiusLg
            default: return theme.spacing.radiusMd
        }
    }
    
    function getTextFont() {
        switch(size) {
            case AppComboBox.Size.Small: return theme.typography.bodySmall
            case AppComboBox.Size.Large: return theme.typography.bodyLarge
            default: return theme.typography.bodyMedium
        }
    }
    
    function getIconSize() {
        switch(size) {
            case AppComboBox.Size.Small: return 16
            case AppComboBox.Size.Large: return 20
            default: return 18
        }
    }
    
    function getBackgroundColor() {
        return theme.colors.inputBackground
    }
    
    function getBorderColor() {
        if (comboBox.activeFocus) return theme.colors.primary
        return theme.colors.inputBorder
    }
    
    function getBorderWidth() {
        return comboBox.activeFocus ? 2 : 1
    }
    
    function getTextColor() {
        if (!comboBox.enabled) return theme.colors.surfaceVariantText
        return theme.colors.inputText
    }
    
    function getPlaceholderColor() {
        return theme.colors.inputPlaceholder
    }
    
    function getIconColor() {
        if (comboBox.activeFocus) return theme.colors.primary
        return theme.colors.surfaceVariantText
    }
}
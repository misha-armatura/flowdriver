import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "components" as Components
import "theme" as ThemePkg

Rectangle {
    id: root
    
    // Get theme from parent or fallback to Theme singleton
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : ThemePkg.Theme
    
    height: theme ? theme.spacing.inputHeight + theme.spacing.sm * 2 : 40
    radius: theme ? theme.spacing.radiusSm : 4
    color: theme ? theme.colors.surfaceContainer : "#f5f5f5"
    border.width: 1
    border.color: theme ? theme.colors.outlineVariant : "#e0e0e0"
    
    property alias name: nameField.text
    property alias value: valueField.text
    property int rowIndex: -1
    
    signal headerRemoved(int index)
    signal headerValueChanged(int index, string name, string value)

    RowLayout {
        anchors.fill: parent
        anchors.margins: theme.spacing.sm
        spacing: theme.spacing.sm
        
        ModernInput {
            id: nameField
            Layout.fillWidth: true
            placeholderText: "Header name"
            size: ModernInput.Size.Small
            onTextChanged: root.headerValueChanged(root.rowIndex, text, valueField.text)
        }

        ModernInput {
            id: valueField
            Layout.fillWidth: true
            placeholderText: "Value"
            size: ModernInput.Size.Small
            onTextChanged: root.headerValueChanged(root.rowIndex, nameField.text, text)
        }

        ModernButton {
            text: "✕"
            variant: ModernButton.Variant.Ghost
            size: ModernButton.Size.Small
            implicitWidth: theme.spacing.buttonHeightSmall
            onClicked: root.headerRemoved(root.rowIndex)
        }
    }
} 
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "components" as Components
import "theme"

Rectangle {
    id: root
    
    height: Spacing.inputHeight + Spacing.sm * 2
    radius: Spacing.radiusSm
    color: Colors.surfaceContainer
    border.width: 1
    border.color: Colors.outlineVariant
    
    property alias name: nameField.text
    property alias value: valueField.text
    property int rowIndex: -1
    
    signal headerRemoved(int index)
    signal headerValueChanged(int index, string name, string value)

    RowLayout {
        anchors.fill: parent
        anchors.margins: Spacing.sm
        spacing: Spacing.sm
        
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
            implicitWidth: Spacing.buttonHeightSmall
            onClicked: root.headerRemoved(root.rowIndex)
        }
    }
} 

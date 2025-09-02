import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "theme"

Rectangle {
    id: root
    
    height: Spacing.inputHeight + Spacing.sm * 2
    radius: Spacing.radiusSm
    color: Colors.surfaceContainer
    border.width: 1
    border.color: Colors.outlineVariant
    
    property alias key: keyField.text
    property alias value: valueField.text
    property int rowIndex: -1
    
    signal paramRemoved(int index)
    signal paramChanged(int index, string key, string value)

    RowLayout {
        anchors.fill: parent
        anchors.margins: Spacing.sm
        spacing: Spacing.sm
        
        ModernInput {
            id: keyField
            Layout.fillWidth: true
            placeholderText: "Parameter name"
            size: ModernInput.Size.Small
            onTextChanged: root.paramChanged(root.rowIndex, text, valueField.text)
        }

        ModernInput {
            id: valueField
            Layout.fillWidth: true
            placeholderText: "Value"
            size: ModernInput.Size.Small
            onTextChanged: root.paramChanged(root.rowIndex, keyField.text, text)
        }

        ModernButton {
            text: "✕"
            variant: ModernButton.Variant.Ghost
            size: ModernButton.Size.Small
            implicitWidth: Spacing.buttonHeightSmall
            onClicked: root.paramRemoved(root.rowIndex)
        }
    }
} 

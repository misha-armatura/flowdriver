import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "theme"

Rectangle {
    id: root
    color: "transparent"
    
    property HeadersModel model: null
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Spacing.md
        spacing: Spacing.md
        
        ModernButton {
            Layout.fillWidth: true
            text: "Add Header"
            variant: ModernButton.Variant.Secondary
            iconName: "+"
            onClicked: {
                if (root.model) {
                    root.model.append("", "")
                }
            }
        }

        ListView {
            id: headersList
            Layout.fillWidth: true
            Layout.fillHeight: true
            model: root.model
            spacing: Spacing.sm
            clip: true
            ScrollBar.vertical: ScrollBar { }
            
            delegate: HeaderRow {
                width: headersList.width
                rowIndex: index
                name: model.name
                value: model.value
                
                onHeaderRemoved: function(index) {
                    root.model.remove(index)
                }
                
                onHeaderValueChanged: function(index, name, value) {
                    root.model.updateValue(index, name, value)
                }
            }
            
            Text {
                anchors.centerIn: parent
                text: "No headers added yet.\nClick 'Add Header' to get started."
                color: Colors.surfaceVariantText
                font.pixelSize: 14
                horizontalAlignment: Text.AlignHCenter
                visible: headersList.count === 0
            }
        }
    }
} 

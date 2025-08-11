import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "theme" as ThemePkg

Rectangle {
    id: root
    color: "transparent"
    
    // Get theme from parent or fallback to Theme singleton
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : ThemePkg.Theme
    
    property HeadersModel model: null
    
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: theme.spacing.md
        spacing: theme.spacing.md
        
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
            spacing: theme.spacing.sm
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
                color: theme.colors.surfaceVariantText
                font: theme.typography.bodyMedium
                horizontalAlignment: Text.AlignHCenter
                visible: headersList.count === 0
            }
        }
    }
} 

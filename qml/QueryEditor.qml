import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "theme"

Rectangle {
    id: root
    color: "transparent"

    property QueryModel model: null

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Spacing.md
        spacing: Spacing.md

        // Add parameter button at the top
        ModernButton {
            text: "Add Query Parameter"
            Layout.fillWidth: true
            variant: ModernButton.Variant.Secondary
            iconName: "+"
            onClicked: root.model.addQuery()
        }

        // Query parameters list
        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: root.model
            spacing: Spacing.sm
            ScrollBar.vertical: ScrollBar { }
            
            delegate: QueryParamRow {
                width: parent.width
                rowIndex: index
                key: model.key
                value: model.value
                onParamRemoved: root.model.removeQuery(index)
                onParamChanged: root.model.updateQuery(index, key, value)
            }
            
            // Show placeholder when empty
            Text {
                anchors.centerIn: parent
                text: "No query parameters added yet.\nClick 'Add Query Parameter' to get started."
                color: Colors.surfaceVariantText
                font.pixelSize: 14
                horizontalAlignment: Text.AlignHCenter
                visible: parent.count === 0
            }
        }
    }
} 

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

    property QueryModel model: null

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: theme.spacing.md
        spacing: theme.spacing.md

        // Add Parameter button at the top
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
            clip: true  // Prevent items from showing outside bounds
            model: root.model
            spacing: theme.spacing.sm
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
                color: theme.colors.surfaceVariantText
                font: theme.typography.bodyMedium
                horizontalAlignment: Text.AlignHCenter
                visible: parent.count === 0
            }
        }
    }
} 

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

    property BodyModel model: null

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: theme.spacing.md
        spacing: theme.spacing.md

        // Content type selector - Fixed layout to prevent click area issues
        Rectangle {
            Layout.fillWidth: true
            height: theme.spacing.inputHeight
            radius: theme.spacing.radiusSm
            color: theme.colors.surfaceContainer
            border.width: 1
            border.color: theme.colors.outlineVariant
            
            RowLayout {
                anchors.fill: parent
                anchors.margins: theme.spacing.sm
                spacing: theme.spacing.md

                Label {
                    text: qsTr("Content Type:")
                    font: theme.typography.labelMedium
                    color: theme.colors.surfaceText
                    Layout.preferredWidth: implicitWidth // Fixed width to prevent expansion
                    Layout.alignment: Qt.AlignVCenter
                }

                ComboBox {
                    id: contentTypeCombo
                    Layout.fillWidth: true
                    model: ["application/json", "text/plain", "application/xml", "application/x-www-form-urlencoded"]
                    currentIndex: {
                        if (!root.model) return 0;
                        const type = root.model.getContentType();
                        const idx = model.indexOf(type);
                        return idx >= 0 ? idx : 0;
                    }
                    onCurrentTextChanged: if (root.model) root.model.setContentType(currentText)
                }

                ModernButton {
                    text: qsTr("Format")
                    variant: ModernButton.Variant.Secondary
                    size: ModernButton.Size.Small
                    enabled: contentTypeCombo.currentText === "application/json"
                    onClicked: if (root.model) root.model.formatJson()
                }
            }
        }

        // Body content with improved styling
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: theme.spacing.radiusSm
            color: theme.colors.surface
            border.width: 1
            border.color: theme.colors.outlineVariant

            ScrollView {
                anchors.fill: parent
                anchors.margins: 1
                clip: true

                TextArea {
                    id: bodyText
                    text: root.model ? root.model.getContent() : ""
                    onTextChanged: {
                        if (root.model) {
                            root.model.content = text
                            console.log("Body content changed:", text);
                        }
                    }
                    font.family: "monospace"
                    font.pixelSize: theme.typography.bodyMedium.pixelSize
                    wrapMode: TextArea.Wrap
                    selectByMouse: true
                    background: null
                    color: theme.colors.surfaceText
                    placeholderText: "Enter request body content..."
                    placeholderTextColor: theme.colors.surfaceVariantText
                }
            }
        }
    }
} 

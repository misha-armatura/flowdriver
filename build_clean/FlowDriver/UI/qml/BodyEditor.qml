// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "components"
import "theme"

Rectangle {
    id: root
    color: "transparent"

    property BodyModel model: null

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Spacing.md
        spacing: Spacing.md

        // Content type selector
        RowLayout {
            Layout.fillWidth: true
            spacing: Spacing.md

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    text: "📄 Content Type"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Colors.surfaceVariantText
                    leftPadding: 4
                }

                SimpleAppComboBox {
                    id: contentTypeCombo
                    Layout.fillWidth: true
                    model: ["application/json", "text/plain", "application/xml", "application/x-www-form-urlencoded"]
                    currentIndex: {
                        if (!root.model) return 0;
                        var type = root.model.getContentType();
                        for (var i = 0; i < model.length; i++) {
                            if (model[i] === type) return i;
                        }
                        return 0;
                    }
                    onActivated: function(index) {
                        if (root.model && model[index]) {
                            root.model.setContentType(model[index])
                        }
                    }
                }
            }

            SimpleAppButton {
                Layout.preferredWidth: 100
                Layout.alignment: Qt.AlignBottom
                text: "Format"
                emoji: "✨"
                variant: SimpleAppButton.Variant.Secondary
                enabled: contentTypeCombo.model[contentTypeCombo.currentIndex] === "application/json"
                onClicked: if (root.model) root.model.formatJson()
            }
        }

        // Body content with clean styling
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Spacing.sm
            color: Colors.inputBackground
            border.width: 1
            border.color: Colors.inputBorder

            ScrollView {
                anchors.fill: parent
                anchors.margins: Spacing.sm
                clip: true

                TextArea {
                    id: bodyText
                    text: root.model ? root.model.getContent() : ""
                    onTextChanged: {
                        if (root.model) {
                            root.model.content = text
                        }
                    }
                    font.family: "monospace"
                    font.pixelSize: 12
                    wrapMode: TextArea.Wrap
                    selectByMouse: true
                    background: null
                    color: Colors.inputText
                    placeholderText: "Enter request body content..."
                    placeholderTextColor: Colors.inputPlaceholder
                }
            }
        }
    }
} 

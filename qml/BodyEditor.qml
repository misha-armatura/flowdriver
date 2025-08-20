import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "components"

Rectangle {
    id: root
    color: "transparent"

    property BodyModel model: null

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 16

        // Content type selector - Clean layout using SimpleApp components
        RowLayout {
            Layout.fillWidth: true
            spacing: 16

            SimpleAppComboBox {
                id: contentTypeCombo
                Layout.fillWidth: true
                label: "Content Type"
                emoji: "📄"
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

            SimpleAppButton {
                Layout.preferredWidth: 100
                Layout.alignment: Qt.AlignVCenter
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
            radius: 8
            color: "#FFFFFF"
            border.width: 1
            border.color: "#E5E5EA"

            ScrollView {
                anchors.fill: parent
                anchors.margins: 8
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
                    font.pixelSize: 12
                    wrapMode: TextArea.Wrap
                    selectByMouse: true
                    background: null
                    color: "#000000"
                    placeholderText: "Enter request body content..."
                    placeholderTextColor: "#8E8E93"
                }
            }
        }
    }
} 

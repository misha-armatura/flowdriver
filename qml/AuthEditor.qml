import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "components"

Rectangle {
    id: root
    color: "transparent"

    property AuthModel model: null

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 16

        // Auth type selection
        SimpleAppComboBox {
            id: authTypeCombo
            Layout.fillWidth: true
            label: "Authentication Type"
            emoji: "🔐"
            model: ["None", "Basic", "Bearer", "API Key"]
            currentIndex: root.model ? root.model.authType : 0
            onActivated: function(index) {
                if (root.model) root.model.authType = index
            }
        }

        // Parameters section
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: authTypeCombo.currentIndex

            Item { }

            // Basic Auth
            ColumnLayout {
                spacing: 16

                SimpleAppTextField {
                    id: usernameField
                    Layout.fillWidth: true
                    label: "Username"
                    emoji: "👤"
                    placeholderText: "Enter username"
                    text: root.model ? root.model.username : ""
                    onTextChanged: if (root.model) root.model.username = text
                }

                SimpleAppTextField {
                    id: passwordField
                    Layout.fillWidth: true
                    label: "Password"
                    emoji: "🔒"
                    placeholderText: "Enter password"
                    // Note: SimpleAppTextField doesn't support echoMode directly
                    text: root.model ? root.model.password : ""
                    onTextChanged: if (root.model) root.model.password = text
                }
            }

            // Bearer Token
            ColumnLayout {
                spacing: 16

                SimpleAppTextField {
                    Layout.fillWidth: true
                    label: "Bearer Token"
                    emoji: "🎫"
                    placeholderText: "Enter bearer token"
                    text: root.model ? root.model.token : ""
                    onTextChanged: if (root.model) root.model.token = text
                }
            }

            // API Key
            ColumnLayout {
                spacing: 16

                SimpleAppTextField {
                    Layout.fillWidth: true
                    label: "Key Name"
                    emoji: "🏷️"
                    placeholderText: "Enter key name (e.g. 'X-API-Key')"
                    text: root.model ? root.model.apiKeyName : ""
                    onTextChanged: if (root.model) root.model.apiKeyName = text
                }

                SimpleAppTextField {
                    Layout.fillWidth: true
                    label: "Key Value"
                    emoji: "🔑"
                    placeholderText: "Enter API key"
                    text: root.model ? root.model.apiKeyValue : ""
                    onTextChanged: if (root.model) root.model.apiKeyValue = text
                }

                SimpleAppComboBox {
                    Layout.fillWidth: true
                    label: "Location"
                    emoji: "📍"
                    model: ["Header", "Query Parameter"]
                    currentIndex: root.model ? root.model.apiKeyLocation : 0
                    onActivated: function(index) {
                        if (root.model) root.model.apiKeyLocation = index
                    }
                }
            }
        }
    }
} 

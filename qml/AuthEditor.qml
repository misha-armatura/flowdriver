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

    property AuthModel model: null
    readonly property int scrollbarGutter: 14

    ScrollView {
        id: authScroll
        anchors.fill: parent
        anchors.margins: Spacing.md
        clip: true
        contentWidth: Math.max(0, availableWidth - root.scrollbarGutter)
        ScrollBar.vertical: FlowScrollBar {}
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        ColumnLayout {
            width: Math.max(0, authScroll.availableWidth - root.scrollbarGutter)
            spacing: Spacing.md

            SimpleAppComboBox {
                id: authTypeCombo
                Layout.fillWidth: true
                label: "Authentication Type"
                model: ["None", "Basic", "Bearer", "API Key"]
                currentIndex: root.model ? root.model.authType : 0
                onActivated: function(index) {
                    if (root.model) root.model.authType = index
                }
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: authTypeCombo.currentIndex

                Item { }

                ColumnLayout {
                    spacing: Spacing.md

                    SimpleAppTextField {
                        id: usernameField
                        Layout.fillWidth: true
                        label: "Username"
                        placeholderText: "Enter username"
                        text: root.model ? root.model.username : ""
                        onTextChanged: if (root.model) root.model.username = text
                    }

                    SimpleAppTextField {
                        id: passwordField
                        Layout.fillWidth: true
                        label: "Password"
                        placeholderText: "Enter password"
                        text: root.model ? root.model.password : ""
                        echoMode: TextInput.Password
                        onTextChanged: if (root.model) root.model.password = text
                    }
                }

                ColumnLayout {
                    spacing: Spacing.md

                    SimpleAppTextField {
                        Layout.fillWidth: true
                        label: "Bearer Token"
                        placeholderText: "Enter bearer token"
                        text: root.model ? root.model.token : ""
                        onTextChanged: if (root.model) root.model.token = text
                    }
                }

                ColumnLayout {
                    spacing: Spacing.md

                    SimpleAppTextField {
                        Layout.fillWidth: true
                        label: "Key Name"
                        placeholderText: "Enter key name (e.g. 'X-API-Key')"
                        text: root.model ? root.model.apiKeyName : ""
                        onTextChanged: if (root.model) root.model.apiKeyName = text
                    }

                    SimpleAppTextField {
                        Layout.fillWidth: true
                        label: "Key Value"
                        placeholderText: "Enter API key"
                        text: root.model ? root.model.apiKeyValue : ""
                        onTextChanged: if (root.model) root.model.apiKeyValue = text
                    }

                    SimpleAppComboBox {
                        Layout.fillWidth: true
                        label: "Location"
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
}

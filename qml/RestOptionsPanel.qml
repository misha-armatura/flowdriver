// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import FlowDriver.UI 1.0
import "components"
import "theme"

ColumnLayout {
    id: root
    required property var restController
    required property var headersModel
    required property var queryModel
    required property var bodyModel
    required property var authModel
    required property var errorBanner

    spacing: Spacing.md
    Layout.fillWidth: true
    Layout.fillHeight: true

    RowLayout {
        Layout.fillWidth: true
        spacing: Spacing.xs

        SimpleAppButton {
            id: headersTab
            Layout.preferredWidth: 100
            text: "Headers"
            emoji: "📋"
            variant: tabBar.currentIndex === 0 ? SimpleAppButton.Variant.Primary : SimpleAppButton.Variant.Secondary
            onClicked: tabBar.currentIndex = 0
        }

        SimpleAppButton {
            id: bodyTab
            Layout.preferredWidth: 100
            text: "Body"
            emoji: "📝"
            variant: tabBar.currentIndex === 1 ? SimpleAppButton.Variant.Primary : SimpleAppButton.Variant.Secondary
            onClicked: tabBar.currentIndex = 1
        }

        SimpleAppButton {
            id: queryTab
            Layout.preferredWidth: 100
            text: "Query"
            emoji: "🔍"
            variant: tabBar.currentIndex === 2 ? SimpleAppButton.Variant.Primary : SimpleAppButton.Variant.Secondary
            onClicked: tabBar.currentIndex = 2
        }

        SimpleAppButton {
            id: authTab
            Layout.preferredWidth: 100
            text: "Auth"
            emoji: "🔒"
            variant: tabBar.currentIndex === 3 ? SimpleAppButton.Variant.Primary : SimpleAppButton.Variant.Secondary
            onClicked: tabBar.currentIndex = 3
        }

        Item { Layout.fillWidth: true }

        SimpleAppComboBox {
            id: exportFormatCombo
            Layout.preferredWidth: 140
            Layout.alignment: Qt.AlignVCenter
            emoji: "📄"
            model: ["JSON", "CSV", "HTML"]
        }

        SimpleAppButton {
            Layout.preferredWidth: 100
            Layout.alignment: Qt.AlignVCenter
            text: "Export"
            emoji: "📊"
            variant: SimpleAppButton.Variant.Secondary
            onClicked: {
                var formats = ["JSON", "CSV", "HTML"]
                try {
                    restController.exportResponse(formats[exportFormatCombo.currentIndex])
                } catch (error) {
                    errorBanner.showError("Export failed: " + error.toString())
                }
            }
        }
    }

    TabBar {
        id: tabBar
        visible: false
        currentIndex: 0
    }

    StackLayout {
        currentIndex: tabBar.currentIndex
        Layout.fillWidth: true
        Layout.fillHeight: true

        ColumnLayout {
            spacing: Spacing.md

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "📋 Headers"
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: Colors.backgroundText
                }
                Item { Layout.fillWidth: true }
                SimpleAppButton {
                    Layout.preferredWidth: 120
                    text: "Add Header"
                    emoji: "➕"
                    variant: SimpleAppButton.Variant.Secondary
                    onClicked: headersModel.append("", "")
                }
            }

            Item {
                id: headersTable
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                property int rowH: 44
                property int headerH: 36
                property int padCell: 12
                property int colSep: 1
                property int colCheck: 40
                property int colKey: 220
                property int colActions: 56
                readonly property int colValue: Math.max(
                    80, width - (colCheck + colKey + colActions + colSep * 3)  // scrollbar handled by spacer
                )

                Rectangle {
                    id: headersFrame
                    anchors.fill: parent
                    color: "transparent"
                    border.color: Colors.inputBorder
                    border.width: 1
                    radius: Spacing.radiusMd
                    antialiasing: true

                    Rectangle {
                        id: headersInner
                        anchors.fill: parent
                        anchors.margins: headersFrame.border.width
                        radius: Math.max(0, headersFrame.radius - headersFrame.border.width)
                        color: Colors.surface
                        clip: true

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 0

                            Rectangle {
                                Layout.fillWidth: true
                                height: headersTable.headerH
                                color: Colors.surfaceVariant
                                radius: headersInner.radius
                                clip: true

                                RowLayout {
                                    anchors.fill: parent
                                    spacing: 0

                                    Item { Layout.preferredWidth: headersTable.colCheck }
                                    Rectangle { Layout.preferredWidth: headersTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                    Item {
                                        Layout.preferredWidth: headersTable.colKey
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left
                                            anchors.leftMargin: headersTable.padCell
                                            text: "Key"
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Colors.backgroundText
                                            elide: Text.ElideRight
                                        }
                                    }

                                    Rectangle { Layout.preferredWidth: headersTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                    Item {
                                        Layout.preferredWidth: headersTable.colValue
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left
                                            anchors.leftMargin: headersTable.padCell
                                            text: "Value"
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Colors.backgroundText
                                            elide: Text.ElideRight
                                        }
                                    }

                                    Rectangle { Layout.preferredWidth: headersTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                    Item { Layout.preferredWidth: headersTable.colActions }

                                    // Spacer = current vertical scrollbar width (keeps header == rows)
                                    Item { Layout.preferredWidth: (vbar.visible ? vbar.width : 0) }
                                }

                                Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: Colors.outlineVariant }
                            }

                            ScrollView {
                                id: sv
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                background: null

                                leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
                                contentWidth: availableWidth

                                ScrollBar.vertical: ScrollBar {
                                    id: vbar
                                    policy: ScrollBar.AsNeeded
                                    interactive: true
                                }

                                // IMPORTANT: use Column, not ColumnLayout, and give it width
                                Column {
                                    id: headersContent
                                    width: sv.availableWidth
                                    spacing: 0

                                    Repeater {
                                        id: headersRepeater
                                        model: headersModel

                                        Rectangle {
                                            width: parent.width
                                            height: headersTable.rowH
                                            color: index % 2 ? Colors.surfaceVariant : "transparent"

                                            RowLayout {
                                                anchors.fill: parent
                                                spacing: 0

                                                Item {
                                                    Layout.preferredWidth: headersTable.colCheck
                                                    Layout.fillHeight: true
                                                    CheckBox {
                                                        anchors.centerIn: parent
                                                        checked: model.enabled !== undefined ? model.enabled : true
                                                        onCheckedChanged: if (headersModel && index >= 0)
                                                            headersModel.setData(headersModel.index(index, 0), checked, headersModel.EnabledRole)
                                                    }
                                                }

                                                Rectangle { Layout.preferredWidth: headersTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                Item {
                                                    Layout.preferredWidth: headersTable.colKey
                                                    Layout.fillHeight: true
                                                    TextField {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: headersTable.padCell
                                                        placeholderText: "Header name"
                                                        text: model.name || ""
                                                        font.pixelSize: 13
                                                        color: Colors.backgroundText
                                                        background: null
                                                        selectByMouse: true
                                                        onTextChanged: if (headersModel && index >= 0)
                                                            headersModel.setData(headersModel.index(index, 0), text, headersModel.NameRole)
                                                    }
                                                }

                                                Rectangle { Layout.preferredWidth: headersTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                Item {
                                                    Layout.preferredWidth: headersTable.colValue
                                                    Layout.fillHeight: true
                                                    TextField {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: headersTable.padCell
                                                        placeholderText: "Header value"
                                                        text: model.value || ""
                                                        font.pixelSize: 13
                                                        color: Colors.backgroundText
                                                        background: null
                                                        selectByMouse: true
                                                        onTextChanged: if (headersModel && index >= 0)
                                                            headersModel.setData(headersModel.index(index, 0), text, headersModel.ValueRole)
                                                    }
                                                }

                                                Rectangle { Layout.preferredWidth: headersTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                Item {
                                                    Layout.preferredWidth: headersTable.colActions
                                                    Layout.fillHeight: true
                                                    Button {
                                                        anchors.fill: parent
                                                        text: "🗑️"
                                                        flat: true
                                                        padding: 0
                                                        leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0
                                                        onClicked: headersModel.remove(index)
                                                        background: Rectangle {
                                                            anchors.fill: parent
                                                            anchors.margins: 4
                                                            radius: 8
                                                            color: parent.hovered ? Colors.errorContainer : "transparent"
                                                        }
                                                    }
                                                }
                                            }

                                            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: Colors.outlineVariant }
                                        }
                                    }

                                    Item {
                                        width: parent.width
                                        height: 100
                                        visible: headersRepeater.count === 0
                                        Text {
                                            anchors.centerIn: parent
                                            text: "No headers added yet.\nClick 'Add Header' to get started."
                                            color: Colors.surfaceVariantText
                                            font.pixelSize: 14
                                            horizontalAlignment: Text.AlignHCenter
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        BodyEditor {
            id: bodyEditor
            model: bodyModel
            clip: true
        }

        ColumnLayout {
            spacing: Spacing.md

            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: "🔍 Query Parameters"
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: Colors.backgroundText
                }
                Item { Layout.fillWidth: true }
                SimpleAppButton {
                    Layout.preferredWidth: 140
                    text: "Add Parameter"
                    emoji: "➕"
                    variant: SimpleAppButton.Variant.Secondary
                    onClicked: queryModel.addQuery()
                }
            }

            Item {
                id: queryTable
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                property int rowH: 44
                property int headerH: 36
                property int padCell: 12
                property int colSep: 1
                property int colCheck: 40
                property int colKey: 220
                property int colActions: 56
                readonly property int colValue: Math.max(
                    80, width - (colCheck + colKey + colActions + colSep * 3)
                )

                Rectangle {
                    id: queryFrame
                    anchors.fill: parent
                    color: "transparent"
                    border.color: Colors.inputBorder
                    border.width: 1
                    radius: Spacing.radiusMd
                    antialiasing: true

                    Rectangle {
                        id: queryInner
                        anchors.fill: parent
                        anchors.margins: queryFrame.border.width
                        radius: Math.max(0, queryFrame.radius - queryFrame.border.width)
                        color: Colors.inputBackground
                        clip: true

                        ColumnLayout {
                            anchors.fill: parent
                            spacing: 0

                            Rectangle {
                                Layout.fillWidth: true
                                height: queryTable.headerH
                                color: Colors.surfaceVariant
                                radius: queryInner.radius
                                clip: true

                                RowLayout {
                                    anchors.fill: parent
                                    spacing: 0

                                    Item { Layout.preferredWidth: queryTable.colCheck }
                                    Rectangle { Layout.preferredWidth: queryTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                    Item {
                                        Layout.preferredWidth: queryTable.colKey
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left
                                            anchors.leftMargin: queryTable.padCell
                                            text: "Key"
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Colors.backgroundText
                                            elide: Text.ElideRight
                                        }
                                    }

                                    Rectangle { Layout.preferredWidth: queryTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                    Item {
                                        Layout.preferredWidth: queryTable.colValue
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.left: parent.left
                                            anchors.leftMargin: queryTable.padCell
                                            text: "Value"
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Colors.backgroundText
                                            elide: Text.ElideRight
                                        }
                                    }

                                    Rectangle { Layout.preferredWidth: queryTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                    Item { Layout.preferredWidth: queryTable.colActions }

                                    // Spacer = actual scrollbar width
                                    Item { Layout.preferredWidth: (vqbar.visible ? vqbar.width : 0) }
                                }

                                Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: Colors.outlineVariant }
                            }

                            ScrollView {
                                id: sqv
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                background: null

                                leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
                                contentWidth: availableWidth

                                ScrollBar.vertical: ScrollBar {
                                    id: vqbar
                                    policy: ScrollBar.AsNeeded
                                    interactive: true
                                }

                                Column {
                                    id: queryContent
                                    width: sqv.availableWidth
                                    spacing: 0

                                    Repeater {
                                        id: queryRepeater
                                        model: queryModel

                                        Rectangle {
                                            width: parent.width
                                            height: queryTable.rowH
                                            color: index % 2 ? Colors.surfaceVariant : "transparent"

                                            RowLayout {
                                                anchors.fill: parent
                                                spacing: 0

                                                Item {
                                                    Layout.preferredWidth: queryTable.colCheck
                                                    Layout.fillHeight: true
                                                    CheckBox {
                                                        anchors.centerIn: parent
                                                        checked: model.enabled !== undefined ? model.enabled : true
                                                        onCheckedChanged: queryModel.setData(
                                                            queryModel.index(index, 0), checked, queryModel.EnabledRole
                                                        )
                                                    }
                                                }

                                                Rectangle { Layout.preferredWidth: queryTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                Item {
                                                    Layout.preferredWidth: queryTable.colKey
                                                    Layout.fillHeight: true
                                                    TextField {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: queryTable.padCell
                                                        placeholderText: "Parameter key"
                                                        text: model.key || ""
                                                        font.pixelSize: 13
                                                        color: Colors.backgroundText
                                                        background: null
                                                        selectByMouse: true
                                                        onTextChanged: if (queryModel && index >= 0)
                                                            queryModel.setData(queryModel.index(index, 0), text, queryModel.KeyRole)
                                                    }
                                                }

                                                Rectangle { Layout.preferredWidth: queryTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                Item {
                                                    Layout.preferredWidth: queryTable.colValue
                                                    Layout.fillHeight: true
                                                    TextField {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: queryTable.padCell
                                                        placeholderText: "Parameter value"
                                                        text: model.value || ""
                                                        font.pixelSize: 13
                                                        color: Colors.backgroundText
                                                        background: null
                                                        selectByMouse: true
                                                        onTextChanged: if (queryModel && index >= 0)
                                                            queryModel.setData(queryModel.index(index, 0), text, queryModel.ValueRole)
                                                    }
                                                }

                                                Rectangle { Layout.preferredWidth: queryTable.colSep; Layout.fillHeight: true; color: Colors.outlineVariant }

                                                Item {
                                                    Layout.preferredWidth: queryTable.colActions
                                                    Layout.fillHeight: true
                                                    Button {
                                                        anchors.fill: parent
                                                        text: "🗑️"
                                                        flat: true
                                                        padding: 0
                                                        leftInset: 0; rightInset: 0; topInset: 0; bottomInset: 0
                                                        onClicked: queryModel.removeQuery(index)
                                                        background: Rectangle {
                                                            anchors.fill: parent
                                                            anchors.margins: 4
                                                            radius: 8
                                                            color: parent.hovered ? Colors.errorContainer : "transparent"
                                                        }
                                                    }
                                                }
                                            }

                                            Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: Colors.outlineVariant }
                                        }
                                    }

                                    Item {
                                        width: parent.width
                                        height: 100
                                        visible: queryRepeater.count === 0
                                        Text {
                                            anchors.centerIn: parent
                                            text: "No query parameters added yet.\nClick 'Add Parameter' to get started."
                                            color: Colors.surfaceVariantText
                                            font.pixelSize: 14
                                            horizontalAlignment: Text.AlignHCenter
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        AuthEditor {
            id: authEditor
            model: authModel
            clip: true
        }
    }
}

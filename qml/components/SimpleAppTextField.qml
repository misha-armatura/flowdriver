// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import "../theme"

Item {
    id: root
    
    property alias text: textField.text
    property alias placeholderText: textField.placeholderText
    property string label: ""
    property bool required: false
    property alias readOnly: textField.readOnly
    property bool clearable: false
    property alias echoMode: textField.echoMode
    property bool multiline: false
    property int minimumHeight: 40
    
    signal accepted()
    signal editingFinished()
    signal clearClicked()
    
    implicitWidth: 250
    implicitHeight: label !== "" ? (multiline ? minimumHeight + 26 : 70) : (multiline ? minimumHeight : 44)
    
    property bool focused: textField.activeFocus
    property bool hasContent: textField.text.length > 0
    
    Text {
        id: labelText
        text: label + (required ? " *" : "")
        font.pixelSize: 12
        font.weight: Font.Medium
        color: focused ? Colors.inputBorderFocused : Colors.surfaceVariantText
        visible: label !== ""
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.leftMargin: 4
        
        Behavior on color {
            ColorAnimation { duration: 150 }
        }
    }
    
    Rectangle {
        id: container
        anchors.top: label !== "" ? labelText.bottom : parent.top
        anchors.topMargin: label !== "" ? 4 : 0
        width: parent.width
        height: multiline ? minimumHeight : 44
        radius: Spacing.radiusMd
        color: Colors.inputBackground
        border.width: focused ? 2 : 1
        border.color: focused ? Colors.inputBorderFocused : Colors.inputBorder
        
        // Smooth transitions
        Behavior on border.color {
            ColorAnimation { duration: 150 }
        }
        
        Behavior on border.width {
            NumberAnimation { duration: 150 }
        }
        
        TextField {
            id: textField
            anchors.left: parent.left
            anchors.right: clearButton.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.leftMargin: 16
            anchors.rightMargin: 8
            anchors.topMargin: multiline ? 12 : 0
            anchors.bottomMargin: multiline ? 12 : 0
            verticalAlignment: multiline ? TextInput.AlignTop : TextInput.AlignVCenter

            font.pixelSize: 14
            font.family: Typography.primaryFont
            color: Colors.inputText
            placeholderTextColor: Colors.inputPlaceholder
            selectByMouse: true
            selectionColor: Colors.inputBorderFocused
            selectedTextColor: Colors.primaryText
            wrapMode: multiline ? TextInput.Wrap : TextInput.NoWrap

            background: null // Remove default background

            onAccepted: if (!multiline) root.accepted()
            onEditingFinished: root.editingFinished()
        }
        
        Item {
            id: clearButton
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            width: visible ? 20 : 0
            height: 20
            visible: clearable && hasContent && !readOnly
            
            Rectangle {
                anchors.centerIn: parent
                width: 18
                height: 18
                radius: 9
                color: Colors.surfaceVariant
                opacity: clearMouseArea.pressed ? 0.7 : (clearMouseArea.containsMouse ? 1.0 : 0.6)
                
                Text {
                    anchors.centerIn: parent
                    text: "x"
                    font.pixelSize: 10
                    color: Colors.surfaceVariantText
                }
                
                MouseArea {
                    id: clearMouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        textField.clear()
                        root.clearClicked()
                    }
                }
                
                Behavior on opacity {
                    NumberAnimation { duration: 150 }
                }
            }
        }
    }
    
    function focusField() {
        textField.forceActiveFocus()
    }
    
    function clearText() {
        textField.clear()
    }
}

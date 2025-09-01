import QtQuick
import QtQuick.Controls

Item {
    id: root
    
    // Public properties
    property alias model: comboBox.model
    property alias currentIndex: comboBox.currentIndex
    property alias currentText: comboBox.currentText
    property string label: ""
    property string emoji: ""
    property bool required: false
    
    // Signals
    signal activated(int index)
    
    // Layout
    implicitWidth: 200
    implicitHeight: label !== "" ? 70 : 44
    
    // Label
    Text {
        id: labelText
        text: emoji + (emoji !== "" ? " " : "") + label + (required ? " *" : "")
        font.pixelSize: 12
        font.weight: Font.Medium
        color: "#8E8E93"
        visible: label !== ""
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.leftMargin: 4
    }
    
    // ComboBox
    ComboBox {
        id: comboBox
        anchors.top: label !== "" ? labelText.bottom : parent.top
        anchors.topMargin: label !== "" ? 4 : 0
        width: parent.width
        height: 44
        
        onActivated: function(index) {
            root.activated(index)
        }
        
        // Custom styling
        background: Rectangle {
            radius: 8
            color: "#FFFFFF"
            border.width: comboBox.activeFocus ? 2 : 1
            border.color: comboBox.activeFocus ? "#34C759" : "#E5E5EA"
            
            // Hover effect
            Rectangle {
                anchors.fill: parent
                radius: parent.radius
                color: "#000000"
                opacity: comboBox.hovered ? 0.04 : 0
                
                Behavior on opacity {
                    NumberAnimation { duration: 150 }
                }
            }
        }
        
        contentItem: Item {
            // Selected text
            Text {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.right: dropdownIcon.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: comboBox.displayText
                font.pixelSize: 14
                color: "#000000"
                elide: Text.ElideRight
            }
            
            // Dropdown arrow
            Text {
                id: dropdownIcon
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: comboBox.popup.visible ? "▲" : "▼"
                font.pixelSize: 12
                color: "#8E8E93"
                
                transform: Rotation {
                    origin.x: dropdownIcon.width / 2
                    origin.y: dropdownIcon.height / 2
                    angle: comboBox.popup.visible ? 180 : 0
                    
                    Behavior on angle {
                        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                    }
                }
            }
        }
        
        // Custom popup
        popup: Popup {
            y: comboBox.height + 4
            width: Math.max(comboBox.width, 200)  // Ensure minimum width for content
            height: Math.min(contentItem.implicitHeight + topPadding + bottomPadding, 300)
            
            topPadding: 4
            bottomPadding: 4
            
            background: Rectangle {
                color: "#FFFFFF"
                radius: 8
                border.width: 1
                border.color: "#E5E5EA"
                
                // Simple shadow
                Rectangle {
                    anchors.fill: parent
                    anchors.topMargin: 2
                    anchors.leftMargin: 1
                    radius: parent.radius
                    color: "#20000000"
                    z: -1
                }
            }
            
            contentItem: ListView {
                clip: true
                implicitHeight: contentHeight
                model: comboBox.delegateModel
                currentIndex: comboBox.highlightedIndex
                
                delegate: ItemDelegate {
                    width: ListView.view.width
                    height: 44  // Match button height
                    
                    required property var model
                    required property int index
                    
                    background: Rectangle {
                        color: parent.hovered ? "#F2F2F7" : "transparent"
                        radius: 4
                        
                        Rectangle {
                            anchors.left: parent.left
                            anchors.leftMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: parent.height * 0.6
                            radius: 2
                            color: "#34C759"
                            visible: index === comboBox.currentIndex
                        }
                    }
                    
                    contentItem: Text {
                        leftPadding: 16
                        rightPadding: 16
                        text: model[comboBox.textRole] || model.toString()
                        font.pixelSize: 14
                        color: "#000000"
                        anchors.verticalCenter: parent.verticalCenter
                        wrapMode: Text.NoWrap
                        // Remove elide to show full text
                    }
                    
                    onClicked: {
                        comboBox.currentIndex = index
                        comboBox.popup.close()
                    }
                }
            }
            
            // Popup animation
            enter: Transition {
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 150 }
                NumberAnimation { property: "scale"; from: 0.95; to: 1; duration: 150; easing.type: Easing.OutCubic }
            }
            
            exit: Transition {
                NumberAnimation { property: "opacity"; from: 1; to: 0; duration: 150 }
                NumberAnimation { property: "scale"; from: 1; to: 0.95; duration: 150; easing.type: Easing.InCubic }
            }
        }
    }
}

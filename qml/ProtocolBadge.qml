// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Layouts
import "theme"

Rectangle {
    id: root
    property string protocol: "REST"
    property bool compact: false

    implicitWidth: row.implicitWidth + 14
    implicitHeight: compact ? 22 : 26
    radius: height / 2
    color: protocolColor(protocol, 0.12)
    border.width: 1
    border.color: protocolColor(protocol, 0.28)

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Rectangle {
            Layout.preferredWidth: 7
            Layout.preferredHeight: 7
            radius: 4
            color: Colors.getProtocolColor(root.protocol)
        }

        Text {
            text: root.protocol
            font.pixelSize: root.compact ? 10 : 11
            font.weight: Font.DemiBold
            color: Colors.textPrimary
        }
    }

    function protocolColor(protocol, alpha) {
        var c = Colors.getProtocolColor(protocol)
        return Qt.rgba(c.r, c.g, c.b, alpha)
    }
}

// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import QtQuick.Controls
import "../theme"

ScrollBar {
    id: root

    policy: ScrollBar.AsNeeded
    interactive: true
    width: 8
    padding: 1

    background: Item {}

    contentItem: Rectangle {
        implicitWidth: 4
        radius: 2
        color: root.pressed ? Colors.textSecondary : Colors.outline
        opacity: root.active ? 0.85 : 0.45
    }
}

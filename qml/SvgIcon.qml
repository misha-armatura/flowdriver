// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

import QtQuick
import "theme"

Image {
    id: root
    property string name: "circle"
    property color iconColor: Colors.textMuted
    property real strokeWidth: 1.75

    width: 16
    height: 16
    sourceSize.width: width
    sourceSize.height: height
    fillMode: Image.PreserveAspectFit
    source: makeSource()

    function iconPath() {
        switch (name) {
        case "activity": return "<polyline points='22 12 18 12 15 21 9 3 6 12 2 12'/>"
        case "archive": return "<rect x='3' y='4' width='18' height='4' rx='1'/><path d='M5 8v11a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V8'/><path d='M10 12h4'/>"
        case "box": return "<path d='M21 8.5 12 3 3 8.5l9 5.5 9-5.5Z'/><path d='M3 8.5V16l9 5 9-5V8.5'/><path d='M12 14v7'/>"
        case "chevron": return "<path d='m9 18 6-6-6-6'/>"
        case "clock": return "<circle cx='12' cy='12' r='9'/><path d='M12 7v5l3 2'/>"
        case "database": return "<ellipse cx='12' cy='5' rx='8' ry='3'/><path d='M4 5v6c0 1.7 3.6 3 8 3s8-1.3 8-3V5'/><path d='M4 11v6c0 1.7 3.6 3 8 3s8-1.3 8-3v-6'/>"
        case "file": return "<path d='M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8Z'/><path d='M14 2v6h6'/>"
        case "layers": return "<path d='m12 2 9 5-9 5-9-5 9-5Z'/><path d='m3 12 9 5 9-5'/><path d='m3 17 9 5 9-5'/>"
        case "play": return "<path d='m8 5 11 7-11 7V5Z'/>"
        case "plug": return "<path d='M12 22v-5'/><path d='M9 8V2'/><path d='M15 8V2'/><path d='M18 8v4a6 6 0 0 1-12 0V8Z'/>"
        case "send": return "<path d='m22 2-7 20-4-9-9-4 20-7Z'/><path d='M22 2 11 13'/>"
        case "settings": return "<circle cx='12' cy='12' r='3'/><path d='M19.4 15a1.7 1.7 0 0 0 .3 1.9l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.9-.3 1.7 1.7 0 0 0-1 1.6V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1-1.6 1.7 1.7 0 0 0-1.9.3l-.1.1A2 2 0 1 1 4.2 17l.1-.1a1.7 1.7 0 0 0 .3-1.9 1.7 1.7 0 0 0-1.6-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.6-1 1.7 1.7 0 0 0-.3-1.9L4.3 7A2 2 0 1 1 7.1 4.2l.1.1a1.7 1.7 0 0 0 1.9.3h.1a1.7 1.7 0 0 0 .9-1.6V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.6 1.7 1.7 0 0 0 1.9-.3l.1-.1A2 2 0 1 1 19.8 7l-.1.1a1.7 1.7 0 0 0-.3 1.9v.1a1.7 1.7 0 0 0 1.6.9h.1a2 2 0 1 1 0 4H21a1.7 1.7 0 0 0-1.6 1Z'/>"
        case "shield": return "<path d='M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10Z'/>"
        case "terminal": return "<path d='m4 17 6-5-6-5'/><path d='M12 19h8'/>"
        case "trash": return "<path d='M3 6h18'/><path d='M8 6V4h8v2'/><path d='M19 6l-1 14H6L5 6'/><path d='M10 11v5'/><path d='M14 11v5'/>"
        default: return "<circle cx='12' cy='12' r='9'/>"
        }
    }

    function makeSource() {
        var color = String(iconColor).replace("#", "%23")
        var svg = "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24' fill='none' stroke='" + color + "' stroke-width='" + strokeWidth + "' stroke-linecap='round' stroke-linejoin='round'>" + iconPath() + "</svg>"
        return "data:image/svg+xml;utf8," + svg
    }
}

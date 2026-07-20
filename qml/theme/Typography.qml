// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

pragma Singleton
import QtQuick

QtObject {
    id: typography

    // Font families
    property string primaryFont: {
        if (Qt.platform.os === "osx") return "Helvetica Neue"
        if (Qt.platform.os === "windows") return "Segoe UI"
        return "Noto Sans"
    }
    property string codeFont: {
        if (Qt.platform.os === "osx") return "Menlo"
        if (Qt.platform.os === "windows") return "Consolas"
        return "DejaVu Sans Mono"
    }

    // Display Text Styles (Large, prominent text)
    property font displayLarge: Qt.font({
        family: primaryFont,
        pixelSize: 57,
        weight: Font.Normal,
        letterSpacing: -0.25
    })

    property font displayMedium: Qt.font({
        family: primaryFont,
        pixelSize: 45,
        weight: Font.Normal,
        letterSpacing: 0
    })

    property font displaySmall: Qt.font({
        family: primaryFont,
        pixelSize: 36,
        weight: Font.Normal,
        letterSpacing: 0
    })

    // Headline Text Styles (Headers, titles)
    property font headlineLarge: Qt.font({
        family: primaryFont,
        pixelSize: 32,
        weight: Font.DemiBold,
        letterSpacing: 0
    })

    property font headlineMedium: Qt.font({
        family: primaryFont,
        pixelSize: 28,
        weight: Font.DemiBold,
        letterSpacing: 0
    })

    property font headlineSmall: Qt.font({
        family: primaryFont,
        pixelSize: 24,
        weight: Font.DemiBold,
        letterSpacing: 0
    })

    // Title Text Styles (Section headers)
    property font titleLarge: Qt.font({
        family: primaryFont,
        pixelSize: 22,
        weight: Font.Medium,
        letterSpacing: 0
    })

    property font titleMedium: Qt.font({
        family: primaryFont,
        pixelSize: 16,
        weight: Font.Medium,
        letterSpacing: 0.15
    })

    property font titleSmall: Qt.font({
        family: primaryFont,
        pixelSize: 14,
        weight: Font.Medium,
        letterSpacing: 0.1
    })

    // Label Text Styles (Buttons, tabs, etc.)
    property font labelLarge: Qt.font({
        family: primaryFont,
        pixelSize: 14,
        weight: Font.Medium,
        letterSpacing: 0.1
    })

    property font labelMedium: Qt.font({
        family: primaryFont,
        pixelSize: 12,
        weight: Font.Medium,
        letterSpacing: 0.5
    })

    property font labelSmall: Qt.font({
        family: primaryFont,
        pixelSize: 11,
        weight: Font.Medium,
        letterSpacing: 0.5
    })

    // Body Text Styles (Main content)
    property font bodyLarge: Qt.font({
        family: primaryFont,
        pixelSize: 16,
        weight: Font.Normal,
        letterSpacing: 0.5
    })

    property font bodyMedium: Qt.font({
        family: primaryFont,
        pixelSize: 14,
        weight: Font.Normal,
        letterSpacing: 0.25
    })

    property font bodySmall: Qt.font({
        family: primaryFont,
        pixelSize: 12,
        weight: Font.Normal,
        letterSpacing: 0.4
    })

    // Code Text Styles (For request/response content)
    property font codeBlock: Qt.font({
        family: codeFont,
        pixelSize: 13,
        weight: Font.Normal,
        letterSpacing: 0
    })

    property font codeInline: Qt.font({
        family: codeFont,
        pixelSize: 12,
        weight: Font.Normal,
        letterSpacing: 0
    })
}

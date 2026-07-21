// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

pragma Singleton
import QtQuick

QtObject {
    id: colors
    
    property color primary: "#2563EB"
    property color primaryVariant: "#1D4ED8"
    property color secondary: "#475569"
    property color secondaryVariant: "#64748B"
    property color accent: "#2563EB"
    property color accentSoft: "#DBEAFE"
    property color accentBorder: "#93C5FD"

    property color background: "#F8FAFC"
    property color surface: "#FFFFFF"
    property color surfaceVariant: "#F1F5F9"
    property color surfaceContainer: "#F8FAFC"
    property color panelSoft: "#F8FAFC"

    property color primaryText: "#FFFFFF"
    property color secondaryText: "#475569"
    property color backgroundText: "#111827"
    property color surfaceText: "#111827"
    property color surfaceVariantText: "#6B7280"
    property color textPrimary: "#111827"
    property color textSecondary: "#475569"
    property color textMuted: "#6B7280"
    
    // State colors - System colors
    property color error: "#FF453A"           // Red
    property color errorContainer: "#FEE2E2"
    property color errorSoft: "#FEE2E2"
    property color errorText: "#FFFFFF"       // White on red
    property color errorContainerText: "#FF453A" // Red text on light background
    
    // Additional error color property for compatibility
    property color errorContainerOn: "#FF453A"
    
    property color warning: "#FF9F0A"         // Orange
    property color warningContainer: "#FFF4E5" // Light Orange Background
    property color warningText: "#FFFFFF"     // White on orange
    property color warningContainerText: "#FF9F0A" // Orange text
    
    property color success: "#059669"
    property color successContainer: "#D1FAE5"
    property color successSoft: "#D1FAE5"
    property color successBorder: "#A7F3D0"
    property color successText: "#FFFFFF"     // White on green
    property color successContainerText: "#34C759" // Green text
    
    property color info: "#2563EB"
    property color infoContainer: "#DBEAFE"
    property color infoSoft: "#DBEAFE"
    property color infoText: "#FFFFFF"        // White on blue
    property color infoContainerText: "#007AFF" // Blue text
    
    // Border & Outline colors - Apple style
    property color outline: "#CBD5E1"
    property color outlineVariant: "#E5E7EB"
    property color border: "#E5E7EB"
    
    // Component Specific colors
    property color inputBackground: "#FFFFFF"  // Pure white inputs
    property color inputBorder: "#E5E5EA"      // Light gray border
    property color inputBorderFocused: "#2563EB"
    property color inputText: "#000000"        // Black text
    property color inputPlaceholder: "#8E8E93" // Gray placeholder
    
    property color buttonPrimary: "#2563EB"
    property color buttonSecondary: "#F2F2F7"  // Light gray secondary
    property color buttonOutline: "transparent"
    property color buttonText: "#000000"       // Black text for secondary
    
    property color cardBackground: "#FFFFFF"   // Pure white cards
    property color cardElevation: "#00000008"  // Subtle shadow
    
    // Protocol status colors
    property color restColor: "#2563EB"
    property color grpcColor: "#7C3AED"
    property color websocketColor: "#EA580C"
    property color zeromqColor: "#0891B2"
    property color graphqlColor: "#DB2777"
    
    // HTTP status colors - System colors
    property color http1xx: "#007AFF"          // Blue for informational
    property color http2xx: "#059669"
    property color http3xx: "#FF9F0A"          // Orange for redirection
    property color http4xx: "#FF453A"          // Red for client error
    property color http5xx: "#FF453A"          // Red for server error
       
    // Simplified utility functions that work in QtObject
    function getStatusColor(statusCode) {
        if (statusCode >= 100 && statusCode < 200) return http1xx
        if (statusCode >= 200 && statusCode < 300) return http2xx
        if (statusCode >= 300 && statusCode < 400) return http3xx
        if (statusCode >= 400 && statusCode < 500) return http4xx
        if (statusCode >= 500) return http5xx
        return outline
    }
    
    function getProtocolColor(protocol) {
        var p = protocol.toLowerCase()
        if (p === "rest") return restColor
        if (p === "grpc") return grpcColor
        if (p === "websocket") return websocketColor
        if (p === "zeromq") return zeromqColor
        if (p === "graphql") return graphqlColor
        return primary
    }
} 

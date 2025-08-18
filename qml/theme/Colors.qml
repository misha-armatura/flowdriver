pragma Singleton
import QtQuick

QtObject {
    id: colors
    
    // Primary Brand Colors - Green Apple Style
    property color primary: "#34C759"          // Apple Green
    property color primaryVariant: "#30D158"   // Light Green
    property color secondary: "#00C7BE"        // Teal
    property color secondaryVariant: "#64D2FF" // Light Blue
    
    // Surface Colors - Clean White Theme
    property color background: "#FFFFFF"       // Pure White
    property color surface: "#FFFFFF"          // Pure White
    property color surfaceVariant: "#F2F2F7"   // iOS Gray 6
    property color surfaceContainer: "#F9F9F9" // Very Light Gray
    
    // Content Colors
    property color primaryText: "#FFFFFF"      // White on green
    property color secondaryText: "#000000"    // Black text
    property color backgroundText: "#000000"   // Black on white
    property color surfaceText: "#000000"      // Black text
    property color surfaceVariantText: "#8E8E93" // iOS Gray 3
    
    // State Colors - Apple System Colors
    property color error: "#FF453A"           // Apple Red
    property color errorContainer: "#FFE5E5"  // Light Red Background
    property color errorText: "#FFFFFF"       // White on red
    property color errorContainerText: "#FF453A" // Red text on light background
    
    // Additional error color property for compatibility
    property color errorContainerOn: "#FF453A"
    
    property color warning: "#FF9F0A"         // Apple Orange
    property color warningContainer: "#FFF4E5" // Light Orange Background
    property color warningText: "#FFFFFF"     // White on orange
    property color warningContainerText: "#FF9F0A" // Orange text
    
    property color success: "#34C759"         // Apple Green (same as primary)
    property color successContainer: "#E8F8EA" // Light Green Background
    property color successText: "#FFFFFF"     // White on green
    property color successContainerText: "#34C759" // Green text
    
    property color info: "#007AFF"            // Apple Blue
    property color infoContainer: "#E5F1FF"   // Light Blue Background
    property color infoText: "#FFFFFF"        // White on blue
    property color infoContainerText: "#007AFF" // Blue text
    
    // Border & Outline Colors - Apple Style
    property color outline: "#C7C7CC"          // iOS Separator
    property color outlineVariant: "#E5E5EA"   // iOS Gray 5
    
    // Component Specific Colors
    property color inputBackground: "#FFFFFF"  // Pure white inputs
    property color inputBorder: "#E5E5EA"      // Light gray border
    property color inputBorderFocused: "#34C759" // Green focus
    property color inputText: "#000000"        // Black text
    property color inputPlaceholder: "#8E8E93" // Gray placeholder
    
    property color buttonPrimary: "#34C759"    // Green primary button
    property color buttonSecondary: "#F2F2F7"  // Light gray secondary
    property color buttonOutline: "transparent"
    property color buttonText: "#000000"       // Black text for secondary
    
    property color cardBackground: "#FFFFFF"   // Pure white cards
    property color cardElevation: "#00000008"  // Subtle shadow
    
    // Protocol Status Colors - Apple Inspired
    property color restColor: "#34C759"        // Green
    property color grpcColor: "#007AFF"        // Blue
    property color websocketColor: "#FF9F0A"   // Orange
    property color zeromqColor: "#AF52DE"      // Purple
    
    // HTTP Status Colors - Apple System Colors
    property color http1xx: "#007AFF"          // Blue for informational
    property color http2xx: "#34C759"          // Green for success
    property color http3xx: "#FF9F0A"          // Orange for redirection
    property color http4xx: "#FF453A"          // Red for client error
    property color http5xx: "#FF453A"          // Red for server error
    
    // Dark Theme Support (can be toggled)
    property bool isDarkTheme: false
    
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
        return primary
    }
} 
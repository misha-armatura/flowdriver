pragma Singleton
import QtQuick

QtObject {
    id: colors
    
    // Primary Brand Colors
    property color primary: "#6200EA"
    property color primaryVariant: "#3700B3"
    property color secondary: "#03DAC6"
    property color secondaryVariant: "#018786"
    
    // Surface Colors
    property color background: "#FFFFFF"
    property color surface: "#FFFFFF" 
    property color surfaceVariant: "#F5F5F5"
    property color surfaceContainer: "#FAFAFA"
    
    // Content Colors
    property color primaryText: "#FFFFFF"
    property color secondaryText: "#000000"
    property color backgroundText: "#1C1B1F"
    property color surfaceText: "#1C1B1F"
    property color surfaceVariantText: "#49454F"
    
    // State Colors
    property color error: "#B3261E"
    property color errorContainer: "#F9DEDC"
    property color errorText: "#FFFFFF"
    property color errorContainerText: "#410E0B"
    
    // Additional error color property for compatibility
    property color errorContainerOn: "#410E0B"
    
    property color warning: "#F57C00"
    property color warningContainer: "#FFF3E0"
    property color warningText: "#FFFFFF"
    property color warningContainerText: "#E65100"
    
    property color success: "#2E7D32"
    property color successContainer: "#E8F5E8"
    property color successText: "#FFFFFF"
    property color successContainerText: "#1B5E20"
    
    property color info: "#1976D2"
    property color infoContainer: "#E3F2FD"
    property color infoText: "#FFFFFF"
    property color infoContainerText: "#0D47A1"
    
    // Border & Outline Colors
    property color outline: "#79747E"
    property color outlineVariant: "#CAC4D0"
    
    // Component Specific Colors
    property color inputBackground: "#F8F9FA"
    property color inputBorder: "#E0E0E0"
    property color inputBorderFocused: "#6200EA"
    property color inputText: "#1C1B1F"
    property color inputPlaceholder: "#757575"
    
    property color buttonPrimary: "#6200EA"
    property color buttonSecondary: "#E8DEF8"
    property color buttonOutline: "transparent"
    property color buttonText: "#1C1B1F"
    
    property color cardBackground: "#FFFFFF"
    property color cardElevation: "#0000001A"
    
    // Protocol Status Colors
    property color restColor: "#4CAF50"
    property color grpcColor: "#2196F3"
    property color websocketColor: "#FF9800"
    property color zeromqColor: "#9C27B0"
    
    // HTTP Status Colors
    property color http1xx: "#1976D2"
    property color http2xx: "#2E7D32"
    property color http3xx: "#F57C00"
    property color http4xx: "#B3261E"
    property color http5xx: "#D32F2F"
    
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
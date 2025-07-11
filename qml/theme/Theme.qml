pragma Singleton
import QtQuick

QtObject {
    id: theme
    
    // Colors
    readonly property QtObject colors: QtObject {
        readonly property color primary: "#6200EA"
        readonly property color primaryVariant: "#3700B3"
        readonly property color secondary: "#03DAC6"
        readonly property color secondaryVariant: "#018786"
        
        readonly property color background: "#FFFFFF"
        readonly property color surface: "#FFFFFF" 
        readonly property color surfaceVariant: "#F5F5F5"
        readonly property color surfaceContainer: "#FAFAFA"
        
        readonly property color primaryText: "#FFFFFF"
        readonly property color secondaryText: "#000000"
        readonly property color backgroundText: "#1C1B1F"
        readonly property color surfaceText: "#1C1B1F"
        readonly property color surfaceVariantText: "#49454F"
        
        readonly property color error: "#B3261E"
        readonly property color errorContainer: "#F9DEDC"
        readonly property color errorText: "#FFFFFF"
        readonly property color errorContainerText: "#410E0B"
        readonly property color errorContainerOn: "#410E0B"
        
        readonly property color warning: "#F57C00"
        readonly property color warningContainer: "#FFF3E0"
        readonly property color warningText: "#FFFFFF"
        readonly property color warningContainerText: "#E65100"
        
        readonly property color success: "#2E7D32"
        readonly property color successContainer: "#E8F5E8"
        readonly property color successText: "#FFFFFF"
        readonly property color successContainerText: "#1B5E20"
        
        readonly property color info: "#1976D2"
        readonly property color infoContainer: "#E3F2FD"
        readonly property color infoText: "#FFFFFF"
        readonly property color infoContainerText: "#0D47A1"
        
        readonly property color outline: "#79747E"
        readonly property color outlineVariant: "#CAC4D0"
        
        readonly property color inputBackground: "#F8F9FA"
        readonly property color inputBorder: "#E0E0E0"
        readonly property color inputBorderFocused: "#6200EA"
        readonly property color inputText: "#1C1B1F"
        readonly property color inputPlaceholder: "#757575"
        
        readonly property color buttonPrimary: "#6200EA"
        readonly property color buttonSecondary: "#E8DEF8"
        readonly property color buttonOutline: "transparent"
        readonly property color buttonText: "#1C1B1F"
        
        readonly property color cardBackground: "#FFFFFF"
        readonly property color cardElevation: "#0000001A"
        
        readonly property color restColor: "#4CAF50"
        readonly property color grpcColor: "#2196F3"
        readonly property color websocketColor: "#FF9800"
        readonly property color zeromqColor: "#9C27B0"
        
        readonly property color http1xx: "#1976D2"
        readonly property color http2xx: "#2E7D32"
        readonly property color http3xx: "#F57C00"
        readonly property color http4xx: "#B3261E"
        readonly property color http5xx: "#D32F2F"
        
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
    
    // Typography
    readonly property QtObject typography: QtObject {
        readonly property font displayLarge: Qt.font({ family: "Inter", pixelSize: 57, weight: Font.Normal })
        readonly property font displayMedium: Qt.font({ family: "Inter", pixelSize: 45, weight: Font.Normal })
        readonly property font displaySmall: Qt.font({ family: "Inter", pixelSize: 36, weight: Font.Normal })
        
        readonly property font headlineLarge: Qt.font({ family: "Inter", pixelSize: 32, weight: Font.Medium })
        readonly property font headlineMedium: Qt.font({ family: "Inter", pixelSize: 28, weight: Font.Medium })
        readonly property font headlineSmall: Qt.font({ family: "Inter", pixelSize: 24, weight: Font.Medium })
        
        readonly property font titleLarge: Qt.font({ family: "Inter", pixelSize: 22, weight: Font.Medium })
        readonly property font titleMedium: Qt.font({ family: "Inter", pixelSize: 16, weight: Font.Medium })
        readonly property font titleSmall: Qt.font({ family: "Inter", pixelSize: 14, weight: Font.Medium })
        
        readonly property font labelLarge: Qt.font({ family: "Inter", pixelSize: 14, weight: Font.Medium })
        readonly property font labelMedium: Qt.font({ family: "Inter", pixelSize: 12, weight: Font.Medium })
        readonly property font labelSmall: Qt.font({ family: "Inter", pixelSize: 11, weight: Font.Medium })
        
        readonly property font bodyLarge: Qt.font({ family: "Inter", pixelSize: 16, weight: Font.Normal })
        readonly property font bodyMedium: Qt.font({ family: "Inter", pixelSize: 14, weight: Font.Normal })
        readonly property font bodySmall: Qt.font({ family: "Inter", pixelSize: 12, weight: Font.Normal })
    }
    
    // Spacing
    readonly property QtObject spacing: QtObject {
        readonly property int unit: 8
        
        readonly property int xs: 4
        readonly property int sm: 8
        readonly property int md: 16
        readonly property int lg: 24
        readonly property int xl: 32
        readonly property int xxl: 48
        readonly property int xxxl: 64
        
        readonly property int componentPadding: 16
        readonly property int sectionSpacing: 24
        readonly property int pageMargin: 32
        
        readonly property int buttonPadding: 16
        readonly property int buttonSpacing: 8
        readonly property int buttonHeight: 40
        readonly property int buttonHeightSmall: 32
        readonly property int buttonHeightLarge: 48
        
        readonly property int inputPadding: 16
        readonly property int inputSpacing: 8
        readonly property int inputHeight: 40
        readonly property int inputHeightSmall: 32
        readonly property int inputHeightLarge: 48
        
        readonly property int cardPadding: 16
        readonly property int cardMargin: 8
        readonly property int cardSpacing: 24
        
        readonly property int radiusXs: 2
        readonly property int radiusSm: 4
        readonly property int radiusMd: 8
        readonly property int radiusLg: 12
        readonly property int radiusXl: 16
        readonly property int radiusXxl: 24
        readonly property int radiusFull: 999
        
        readonly property int iconXs: 12
        readonly property int iconSm: 16
        readonly property int iconMd: 24
        readonly property int iconLg: 32
        readonly property int iconXl: 40
        readonly property int iconXxl: 48
        
        readonly property int toolbarHeight: 56
        readonly property int sidebarWidth: 280
        readonly property int sidebarWidthCollapsed: 60
        readonly property int headerHeight: 64
        readonly property int footerHeight: 48
        
        readonly property int contentMaxWidth: 1200
        readonly property int contentMargin: 32
        readonly property int contentPadding: 24
        
        readonly property int listItemHeight: 48
        readonly property int listItemPadding: 16
        readonly property int tableRowHeight: 40
        readonly property int tableHeaderHeight: 48
        readonly property int tableCellPadding: 8
        
        readonly property int modalPadding: 32
        readonly property int modalMargin: 24
        readonly property int dialogPadding: 24
        readonly property int dialogMargin: 16
        
        readonly property int animationFast: 150
        readonly property int animationMedium: 300
        readonly property int animationSlow: 500
        readonly property int animationXSlow: 800
        
        readonly property int zIndexBase: 0
        readonly property int zIndexRaised: 10
        readonly property int zIndexFloating: 100
        readonly property int zIndexModal: 1000
        readonly property int zIndexPopover: 1100
        readonly property int zIndexTooltip: 1200
        readonly property int zIndexNotification: 1300
        
        readonly property int elevationNone: 0
        readonly property int elevationLow: 1
        readonly property int elevationMedium: 2
        readonly property int elevationHigh: 3
        readonly property int elevationHighest: 4
        
        readonly property int breakpointXs: 576
        readonly property int breakpointSm: 768
        readonly property int breakpointMd: 992
        readonly property int breakpointLg: 1200
        readonly property int breakpointXl: 1400
        
        function getSpacing(multiplier) {
            return unit * multiplier
        }
        
        function getRadius(size) {
            switch(size) {
                case "xs": return radiusXs
                case "sm": return radiusSm
                case "md": return radiusMd
                case "lg": return radiusLg
                case "xl": return radiusXl
                case "xxl": return radiusXxl
                case "full": return radiusFull
                default: return radiusMd
            }
        }
        
        function getIconSize(size) {
            switch(size) {
                case "xs": return iconXs
                case "sm": return iconSm
                case "md": return iconMd
                case "lg": return iconLg
                case "xl": return iconXl
                case "xxl": return iconXxl
                default: return iconMd
            }
        }
    }
} 
// Copyright (c) 2025 FlowDriver Contributors
// SPDX-License-Identifier: MIT

pragma Singleton
import QtQuick

QtObject {
    id: spacing
    
    // Base spacing unit (8px system)
    property int unit: 8
    
    // Micro spacing (for fine adjustments)
    property int xs: unit * 0.5    // 4px
    property int sm: unit * 1      // 8px
    property int md: unit * 2      // 16px
    property int lg: unit * 3      // 24px
    property int xl: unit * 4      // 32px
    property int xxl: unit * 6     // 48px
    property int xxxl: unit * 8    // 64px
    
    // Component-specific spacing
    property int componentPadding: md      // 16px
    property int sectionSpacing: md        // 16px (reduced from 24px for less vertical space)
    property int pageMargin: xl            // 32px
    
    // Button spacing
    property int buttonPadding: md         // 16px
    property int buttonSpacing: sm         // 8px
    property int buttonHeight: 40
    property int buttonHeightSmall: 32
    property int buttonHeightLarge: 48
    
    // Input field spacing
    property int inputPadding: md          // 16px
    property int inputSpacing: sm          // 8px
    property int inputHeight: 40
    property int inputHeightSmall: 32
    property int inputHeightLarge: 48
    
    // Card spacing
    property int cardPadding: md           // 16px
    property int cardMargin: sm            // 8px
    property int cardSpacing: lg           // 24px
    
    // Border radius
    property int radiusXs: 2
    property int radiusSm: 4
    property int radiusMd: 8
    property int radiusLg: 12
    property int radiusXl: 16
    property int radiusXxl: 24
    property int radiusFull: 999
    
    // Icon sizes
    property int iconXs: 12
    property int iconSm: 16
    property int iconMd: 24
    property int iconLg: 32
    property int iconXl: 40
    property int iconXxl: 48
    
    // Layout spacing
    property int toolbarHeight: 56
    property int sidebarWidth: 280
    property int sidebarWidthCollapsed: 60
    property int headerHeight: 64
    property int footerHeight: 48
    
    // Content spacing
    property int contentMaxWidth: 1200
    property int contentMargin: xl         // 32px
    property int contentPadding: lg        // 24px
    
    // List and table spacing
    property int listItemHeight: 48
    property int listItemPadding: md       // 16px
    property int tableRowHeight: 40
    property int tableHeaderHeight: 48
    property int tableCellPadding: sm      // 8px
    
    // Modal and dialog spacing
    property int modalPadding: xl          // 32px
    property int modalMargin: lg           // 24px
    property int dialogPadding: lg         // 24px
    property int dialogMargin: md          // 16px
    
    // Animation and transition
    property int animationFast: 150
    property int animationMedium: 300
    property int animationSlow: 500
    property int animationXSlow: 800
    
    // Z-index layers
    property int zIndexBase: 0
    property int zIndexRaised: 10
    property int zIndexFloating: 100
    property int zIndexModal: 1000
    property int zIndexPopover: 1100
    property int zIndexTooltip: 1200
    property int zIndexNotification: 1300
    
    // Elevation shadows
    property int elevationNone: 0
    property int elevationLow: 1
    property int elevationMedium: 2
    property int elevationHigh: 3
    property int elevationHighest: 4
    
    // Responsive breakpoints
    property int breakpointXs: 576
    property int breakpointSm: 768
    property int breakpointMd: 992
    property int breakpointLg: 1200
    property int breakpointXl: 1400
    
    // Utility functions for consistent spacing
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

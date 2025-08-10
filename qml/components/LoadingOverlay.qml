import QtQuick

Item {
    id: loadingOverlay
    
    // Get theme from parent
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : null
    
    // Public properties
    property bool isVisible: false
    property string message: "Loading..."
    property bool blocking: true
    property real backgroundOpacity: 0.6
    
    // Size variants
    enum Size {
        Small,
        Medium,
        Large
    }
    property int size: LoadingOverlay.Size.Medium
    
    anchors.fill: parent
    z: theme.spacing.zIndexModal
    visible: isVisible
    opacity: isVisible ? 1 : 0
    
    Behavior on opacity {
        NumberAnimation { 
            duration: theme.spacing.animationMedium
            easing.type: Easing.OutCubic
        }
    }
    
    // Background overlay
    Rectangle {
        anchors.fill: parent
        color: theme.colors.surfaceText
        opacity: backgroundOpacity
        visible: blocking
        
        MouseArea {
            anchors.fill: parent
            enabled: blocking
            hoverEnabled: false
        }
    }
    
    // Loading container
    Rectangle {
        id: loadingContainer
        anchors.centerIn: parent
        width: getContainerSize()
        height: width
        radius: theme.spacing.radiusLg
        color: theme.colors.surface
        border.width: 1
        border.color: theme.colors.outlineVariant
        
        Column {
            anchors.centerIn: parent
            spacing: theme.spacing.md
            
            // Spinner
            Item {
                id: spinnerContainer
                width: getSpinnerSize()
                height: width
                anchors.horizontalCenter: parent.horizontalCenter
                
                // Outer ring
                Rectangle {
                    id: outerRing
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: getSpinnerStroke()
                    border.color: theme.colors.primary
                    opacity: 0.2
                }
                
                // Spinning arc
                Rectangle {
                    id: spinningArc
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: getSpinnerStroke()
                    border.color: theme.colors.primary
                    
                    // Create arc effect by masking
                    Rectangle {
                        width: parent.width / 2
                        height: parent.height / 2
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        color: theme.colors.surface
                    }
                    
                    Rectangle {
                        width: parent.width / 2
                        height: parent.height / 2
                        anchors.left: parent.left
                        anchors.top: parent.top
                        color: theme.colors.surface
                    }
                    
                    Rectangle {
                        width: parent.width / 2
                        height: parent.height / 2
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        color: theme.colors.surface
                    }
                    
                    RotationAnimation on rotation {
                        loops: Animation.Infinite
                        from: 0
                        to: 360
                        duration: 1000
                        running: loadingOverlay.isVisible
                        easing.type: Easing.Linear
                    }
                }
                
                // Center dot
                Rectangle {
                    width: getSpinnerStroke() * 2
                    height: width
                    radius: width / 2
                    color: theme.colors.primary
                    anchors.centerIn: parent
                }
            }
            
            // Loading message
            Text {
                text: message
                font: getMessageFont()
                color: theme.colors.surfaceText
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                visible: message !== ""
            }
        }
        
        // Scale animation on show/hide
        scale: loadingOverlay.isVisible ? 1.0 : 0.8
        Behavior on scale {
            NumberAnimation {
                duration: theme.spacing.animationMedium
                easing.type: Easing.OutBack
            }
        }
    }
    
    // Utility functions
    function getContainerSize() {
        switch(size) {
            case LoadingOverlay.Size.Small: return 80
            case LoadingOverlay.Size.Large: return 160
            default: return 120 // Medium
        }
    }
    
    function getSpinnerSize() {
        switch(size) {
            case LoadingOverlay.Size.Small: return 24
            case LoadingOverlay.Size.Large: return 48
            default: return 32 // Medium
        }
    }
    
    function getSpinnerStroke() {
        switch(size) {
            case LoadingOverlay.Size.Small: return 2
            case LoadingOverlay.Size.Large: return 4
            default: return 3 // Medium
        }
    }
    
    function getMessageFont() {
        switch(size) {
            case LoadingOverlay.Size.Small: return theme.typography.bodySmall
            case LoadingOverlay.Size.Large: return theme.typography.bodyLarge
            default: return theme.typography.bodyMedium
        }
    }
    
    // Public methods
    function show(loadingMessage = "") {
        if (loadingMessage !== "") {
            message = loadingMessage
        }
        isVisible = true
    }
    
    function hide() {
        isVisible = false
    }
} 
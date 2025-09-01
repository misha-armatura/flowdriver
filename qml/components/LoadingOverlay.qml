import QtQuick

Item {
    id: loadingOverlay
    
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
    z: 2000
    visible: isVisible
    opacity: isVisible ? 1 : 0
    
    // NO ROTATION OR TRANSFORM PROPERTIES
    
    Behavior on opacity {
        NumberAnimation { 
            duration: 200
            easing.type: Easing.OutCubic
        }
    }
    
    // Background overlay
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: backgroundOpacity
        visible: blocking
        
        MouseArea {
            anchors.fill: parent
            enabled: blocking
            hoverEnabled: false
        }
    }
    
    // Modern loading dialog
    Rectangle {
        id: loadingDialog
        anchors.centerIn: parent
        width: 280
        height: 140
        radius: 16
        color: "#FFFFFF"
        
        // Modern shadow
        Rectangle {
            anchors.fill: parent
            anchors.topMargin: 4
            anchors.leftMargin: 2
            radius: parent.radius
            color: "#40000000"
            z: -1
        }
        
        Column {
            anchors.centerIn: parent
            spacing: 20
            
            // Simple green circle - NO ANIMATIONS
            Rectangle {
                width: 40
                height: 40
                radius: 20
                color: "#34C759"
                anchors.horizontalCenter: parent.horizontalCenter
                
                // Inner white circle
                Rectangle {
                    width: 20
                    height: 20
                    radius: 10
                    color: "#FFFFFF"
                    anchors.centerIn: parent
                    
                    // Small green dot in center
                    Rectangle {
                        width: 6
                        height: 6
                        radius: 3
                        color: "#34C759"
                        anchors.centerIn: parent
                    }
                }
            }
            
            // Loading message
            Text {
                text: message
                font.family: "Inter"
                font.pixelSize: 14
                font.weight: Font.Medium
                color: "#000000"
                anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter
                visible: message !== ""
            }
        }
        
        // NO SCALE ANIMATION TO AVOID INTERFERENCE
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
        return Qt.font({ family: "Inter", pixelSize: 14, weight: Font.Medium })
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
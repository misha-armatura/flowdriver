import QtQuick

Rectangle {
    id: modernCard
    
    // Get theme from parent
    property var theme: (typeof parent !== 'undefined' && parent && parent.theme) ? parent.theme : null
    
    // Public properties
    property int elevation: theme.spacing.elevationLow
    property bool clickable: false
    property bool hovered: mouseArea.containsMouse
    property alias contentItem: contentContainer.children
    
    // Styling
    radius: theme.spacing.radiusMd
    color: theme.colors.surface
    border.width: 1
    border.color: theme.colors.outlineVariant
    
    // Default sizing
    implicitWidth: 280
    implicitHeight: contentContainer.implicitHeight + theme.spacing.cardPadding * 2
    
    // Content container
    Item {
        id: contentContainer
        anchors.fill: parent
        anchors.margins: theme.spacing.cardPadding
    }
    
    // Mouse interaction (if clickable)
    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: clickable
        hoverEnabled: clickable
        cursorShape: clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        
        onClicked: modernCard.clicked()
    }
    
    // Simple elevation effect using border
    Rectangle {
        anchors.fill: parent
        anchors.margins: -1
        radius: parent.radius + 1
        color: "transparent"
        border.width: elevation > 0 ? 1 : 0
        border.color: Qt.rgba(0, 0, 0, 0.1)
        z: -1
    }
    
    // Hover effect for clickable cards
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: theme.colors.surfaceText
        opacity: clickable && hovered ? 0.04 : 0
        
        Behavior on opacity {
            NumberAnimation { duration: theme.spacing.animationFast }
        }
    }
    
    // Press effect for clickable cards
    scale: clickable && mouseArea.pressed ? 0.98 : 1.0
    Behavior on scale {
        NumberAnimation { duration: theme.spacing.animationFast }
    }
    
    // Signals
    signal clicked()
} 
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"
import "theme" as ThemePkg

ApplicationWindow {
    id: demoWindow
    visible: true
    width: 1000
    height: 700
    title: "FlowDriver - New Components Demo"
    
    // Simple theme for demo
    property QtObject theme: QtObject {
        property QtObject colors: QtObject {
            property color primary: "#34C759"
            property color primaryText: "#FFFFFF"
            property color background: "#FFFFFF"
            property color surface: "#FFFFFF"
            property color surfaceVariant: "#F2F2F7"
            property color surfaceContainer: "#F9F9F9"
            property color surfaceText: "#000000"
            property color surfaceVariantText: "#8E8E93"
            property color inputBackground: "#FFFFFF"
            property color inputBorder: "#E5E5EA"
            property color outline: "#C7C7CC"
            property color error: "#FF453A"
            property color errorContainer: "#FFE5E5"
            property color cardElevation: "#00000008"
        }
        property QtObject spacing: QtObject {
            property int sm: 8
            property int md: 16
            property int lg: 24
            property int radiusSm: 4
            property int radiusMd: 8
            property int radiusLg: 12
            property int animationFast: 150
        }
        property QtObject typography: QtObject {
            property font labelLarge: Qt.font({ family: "Inter", pixelSize: 14, weight: Font.Medium })
            property font bodyMedium: Qt.font({ family: "Inter", pixelSize: 14, weight: Font.Normal })
        }
    }
    
    Rectangle {
        anchors.fill: parent
        color: theme.colors.background
    }
    
    ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth
        
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: theme.spacing.lg
            spacing: theme.spacing.lg
            
            // Title
            Text {
                text: "🎨 FlowDriver New Components"
                font.pixelSize: 24
                font.weight: Font.Bold
                color: theme.colors.surfaceText
                Layout.alignment: Qt.AlignHCenter
            }
            
            // Buttons Section
            ColumnLayout {
                Layout.fillWidth: true
                spacing: theme.spacing.md
                
                Text {
                    text: "🔘 Buttons"
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: theme.colors.surfaceText
                }
                
                RowLayout {
                    spacing: theme.spacing.md
                    
                    AppButton {
                        text: "Primary"
                        emoji: "⭐"
                        variant: AppButton.Variant.Primary
                        theme: demoWindow.theme
                    }
                    
                    AppButton {
                        text: "Secondary"
                        emoji: "📋"
                        variant: AppButton.Variant.Secondary
                        theme: demoWindow.theme
                    }
                    
                    AppButton {
                        text: "Delete"
                        emoji: "🗑️"
                        variant: AppButton.Variant.Destructive
                        theme: demoWindow.theme
                    }
                    
                    AppButton {
                        text: "Outline"
                        emoji: "⭕"
                        variant: AppButton.Variant.Outline
                        theme: demoWindow.theme
                    }
                    
                    AppButton {
                        text: "Loading"
                        emoji: "⏳"
                        loading: true
                        variant: AppButton.Variant.Primary
                        theme: demoWindow.theme
                    }
                }
            }
            
            // Text Fields Section
            ColumnLayout {
                Layout.fillWidth: true
                spacing: theme.spacing.md
                
                Text {
                    text: "📝 Text Fields"
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: theme.colors.surfaceText
                }
                
                GridLayout {
                    columns: 2
                    rowSpacing: theme.spacing.md
                    columnSpacing: theme.spacing.md
                    Layout.fillWidth: true
                    
                    AppTextField {
                        Layout.fillWidth: true
                        label: "URL"
                        emoji: "🌐"
                        placeholderText: "https://api.example.com"
                        clearable: true
                        theme: demoWindow.theme
                    }
                    
                    AppTextField {
                        Layout.fillWidth: true
                        label: "API Key"
                        emoji: "🔑"
                        placeholderText: "Enter your API key"
                        required: true
                        theme: demoWindow.theme
                    }
                    
                    AppTextField {
                        Layout.fillWidth: true
                        label: "Search"
                        emoji: "🔍"
                        trailingEmoji: "📂"
                        placeholderText: "Search files"
                        variant: AppTextField.Variant.Outlined
                        theme: demoWindow.theme
                    }
                    
                    AppTextField {
                        Layout.fillWidth: true
                        label: "Error Example"
                        emoji: "⚠️"
                        text: "invalid-email"
                        errorText: "Please enter a valid email address"
                        theme: demoWindow.theme
                    }
                }
            }
            
            // ComboBox Section
            ColumnLayout {
                Layout.fillWidth: true
                spacing: theme.spacing.md
                
                Text {
                    text: "📋 Combo Boxes"
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: theme.colors.surfaceText
                }
                
                RowLayout {
                    spacing: theme.spacing.md
                    Layout.fillWidth: true
                    
                    AppComboBox {
                        Layout.preferredWidth: 200
                        label: "Protocol"
                        emoji: "🔗"
                        model: [
                            {text: "🌐 REST", value: "REST"},
                            {text: "⚡ gRPC", value: "gRPC"},
                            {text: "🔌 WebSocket", value: "WebSocket"},
                            {text: "📡 ZeroMQ", value: "ZeroMQ"}
                        ]
                        theme: demoWindow.theme
                    }
                    
                    AppComboBox {
                        Layout.preferredWidth: 150
                        label: "HTTP Method"
                        emoji: "📝"
                        model: [
                            {text: "GET", emoji: "📥"},
                            {text: "POST", emoji: "📤"},
                            {text: "PUT", emoji: "✏️"},
                            {text: "DELETE", emoji: "🗑️"}
                        ]
                        theme: demoWindow.theme
                    }
                }
            }
            
            // Cards Section
            ColumnLayout {
                Layout.fillWidth: true
                spacing: theme.spacing.md
                
                Text {
                    text: "🃏 Cards"
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: theme.colors.surfaceText
                }
                
                RowLayout {
                    spacing: theme.spacing.md
                    Layout.fillWidth: true
                    
                    AppCard {
                        Layout.preferredWidth: 250
                        Layout.preferredHeight: 120
                        variant: AppCard.Variant.Elevated
                        emoji: "🎯"
                        title: "API Tests"
                        subtitle: "Run your API tests"
                        interactive: true
                        theme: demoWindow.theme
                        
                        onClicked: {
                            console.log("Card clicked!")
                        }
                    }
                    
                    AppCard {
                        Layout.preferredWidth: 250
                        Layout.preferredHeight: 120
                        variant: AppCard.Variant.Outlined
                        emoji: "📊"
                        title: "Analytics"
                        subtitle: "View request analytics"
                        interactive: true
                        selected: true
                        theme: demoWindow.theme
                    }
                    
                    AppCard {
                        Layout.preferredWidth: 250
                        Layout.preferredHeight: 120
                        variant: AppCard.Variant.Filled
                        emoji: "⚙️"
                        title: "Settings"
                        subtitle: "Configure your app"
                        interactive: true
                        theme: demoWindow.theme
                    }
                }
            }
            
            // Dialog Demo Section
            ColumnLayout {
                Layout.fillWidth: true
                spacing: theme.spacing.md
                
                Text {
                    text: "💬 Dialogs"
                    font.pixelSize: 18
                    font.weight: Font.Medium
                    color: theme.colors.surfaceText
                }
                
                RowLayout {
                    spacing: theme.spacing.md
                    
                    AppButton {
                        text: "Open Modal"
                        emoji: "🪟"
                        variant: AppButton.Variant.Primary
                        onClicked: modalDemo.open()
                        theme: demoWindow.theme
                    }
                    
                    AppButton {
                        text: "Show Sheet"
                        emoji: "📄"
                        variant: AppButton.Variant.Secondary
                        onClicked: sheetDemo.open()
                        theme: demoWindow.theme
                    }
                    
                    AppButton {
                        text: "Info Popover"
                        emoji: "💭"
                        variant: AppButton.Variant.Outline
                        onClicked: popoverDemo.open()
                        theme: demoWindow.theme
                    }
                }
            }
            
            Item { Layout.fillHeight: true }
        }
    }
    
    // Demo Dialogs
    AppDialog {
        id: modalDemo
        variant: AppDialog.Variant.Modal
        size: AppDialog.Size.Medium
        emoji: "🪟"
        dialogTitle: "Demo Modal"
        dialogSubtitle: "This is a sample modal dialog"
        theme: demoWindow.theme
        
        contentComponent: Component {
            ColumnLayout {
                spacing: contentPadding
                width: parent.width
                
                Text {
                    text: "This modal demonstrates the new AppDialog component with modern styling and smooth animations."
                    wrapMode: Text.WordWrap
                    color: dialogTheme.colors.surfaceText
                    Layout.fillWidth: true
                }
                
                AppTextField {
                    Layout.fillWidth: true
                    label: "Sample Input"
                    emoji: "✏️"
                    placeholderText: "Type something here"
                    theme: dialogTheme
                }
            }
        }
        
        footerComponent: Component {
            RowLayout {
                width: parent.width
                
                Item { Layout.fillWidth: true }
                
                AppButton {
                    text: "Cancel"
                    emoji: "❌"
                    variant: AppButton.Variant.Secondary
                    onClicked: modalDemo.close()
                    theme: dialogTheme
                }
                
                AppButton {
                    text: "Save"
                    emoji: "💾"
                    variant: AppButton.Variant.Primary
                    onClicked: modalDemo.close()
                    theme: dialogTheme
                }
            }
        }
    }
    
    AppDialog {
        id: sheetDemo
        variant: AppDialog.Variant.Sheet
        size: AppDialog.Size.Medium
        emoji: "📄"
        dialogTitle: "Bottom Sheet"
        dialogSubtitle: "Slides up from bottom"
        theme: demoWindow.theme
        
        contentComponent: Component {
            Text {
                text: "This bottom sheet slides up smoothly with a modern animation. Perfect for mobile-like interactions on desktop."
                wrapMode: Text.WordWrap
                color: dialogTheme.colors.surfaceText
            }
        }
    }
    
    AppDialog {
        id: popoverDemo
        variant: AppDialog.Variant.Popover
        size: AppDialog.Size.Small
        emoji: "💭"
        dialogTitle: "Quick Info"
        theme: demoWindow.theme
        
        contentComponent: Component {
            Text {
                text: "Small, lightweight popover for quick information or actions. ✨"
                wrapMode: Text.WordWrap
                color: dialogTheme.colors.surfaceText
            }
        }
    }
}
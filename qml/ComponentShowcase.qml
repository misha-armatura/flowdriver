import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"
import "theme" as ThemePkg

ApplicationWindow {
    id: showcase
    visible: true
    width: 1200
    height: 900
    title: "FlowDriver Component Showcase"
    
    property var theme: ThemePkg.Theme
    
    // Background
    Rectangle {
        anchors.fill: parent
        color: theme.colors.background
    }
    
    ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth
        
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: theme.spacing.xl
            spacing: theme.spacing.xl
            
            // Header
            AppCard {
                Layout.fillWidth: true
                variant: AppCard.Variant.Elevated
                size: AppCard.Size.Large
                emoji: "🎨"
                title: "FlowDriver UI Showcase"
                subtitle: "Modern Apple HIG inspired components"
                theme: showcase.theme
            }
            
            // Buttons section
            AppCard {
                Layout.fillWidth: true
                variant: AppCard.Variant.Elevated
                emoji: "🔘"
                title: "Buttons"
                subtitle: "Different button variants and sizes"
                theme: showcase.theme
                
                content: Component {
                    GridLayout {
                        columns: 3
                        rowSpacing: contentPadding
                        columnSpacing: contentPadding
                        
                        property int contentPadding: dialogTheme.spacing.md
                        
                        // Primary buttons
                        AppButton {
                            text: "Primary"
                            emoji: "⭐"
                            variant: AppButton.Variant.Primary
                            size: AppButton.Size.Small
                            theme: dialogTheme
                        }
                        
                        AppButton {
                            text: "Primary"
                            emoji: "⭐"
                            variant: AppButton.Variant.Primary
                            size: AppButton.Size.Medium
                            theme: dialogTheme
                        }
                        
                        AppButton {
                            text: "Primary"
                            emoji: "⭐"
                            variant: AppButton.Variant.Primary
                            size: AppButton.Size.Large
                            theme: dialogTheme
                        }
                        
                        // Secondary buttons
                        AppButton {
                            text: "Secondary"
                            emoji: "📋"
                            variant: AppButton.Variant.Secondary
                            size: AppButton.Size.Small
                            theme: dialogTheme
                        }
                        
                        AppButton {
                            text: "Secondary"
                            emoji: "📋"
                            variant: AppButton.Variant.Secondary
                            size: AppButton.Size.Medium
                            theme: dialogTheme
                        }
                        
                        AppButton {
                            text: "Secondary"
                            emoji: "📋"
                            variant: AppButton.Variant.Secondary
                            size: AppButton.Size.Large
                            theme: dialogTheme
                        }
                        
                        // Destructive buttons
                        AppButton {
                            text: "Delete"
                            emoji: "🗑️"
                            variant: AppButton.Variant.Destructive
                            size: AppButton.Size.Small
                            theme: dialogTheme
                        }
                        
                        AppButton {
                            text: "Delete"
                            emoji: "🗑️"
                            variant: AppButton.Variant.Destructive
                            size: AppButton.Size.Medium
                            theme: dialogTheme
                        }
                        
                        AppButton {
                            text: "Delete"
                            emoji: "🗑️"
                            variant: AppButton.Variant.Destructive
                            size: AppButton.Size.Large
                            theme: dialogTheme
                        }
                        
                        // Outline buttons
                        AppButton {
                            text: "Outline"
                            emoji: "⭕"
                            variant: AppButton.Variant.Outline
                            size: AppButton.Size.Medium
                            theme: dialogTheme
                        }
                        
                        // Plain buttons
                        AppButton {
                            text: "Plain"
                            emoji: "📝"
                            variant: AppButton.Variant.Plain
                            size: AppButton.Size.Medium
                            theme: dialogTheme
                        }
                        
                        // Loading button
                        AppButton {
                            text: "Loading"
                            emoji: "⏳"
                            loading: true
                            variant: AppButton.Variant.Primary
                            size: AppButton.Size.Medium
                            theme: dialogTheme
                        }
                    }
                }
            }
            
            // Text Fields section
            AppCard {
                Layout.fillWidth: true
                variant: AppCard.Variant.Elevated
                emoji: "📝"
                title: "Text Fields"
                subtitle: "Input fields with different variants"
                theme: showcase.theme
                
                content: Component {
                    GridLayout {
                        columns: 2
                        rowSpacing: contentPadding
                        columnSpacing: contentPadding
                        
                        property int contentPadding: dialogTheme.spacing.lg
                        
                        AppTextField {
                            Layout.fillWidth: true
                            label: "Standard Field"
                            emoji: "✏️"
                            placeholderText: "Enter some text"
                            variant: AppTextField.Variant.Filled
                            theme: dialogTheme
                        }
                        
                        AppTextField {
                            Layout.fillWidth: true
                            label: "With Helper Text"
                            emoji: "💡"
                            placeholderText: "Type here"
                            helperText: "This is helpful information"
                            variant: AppTextField.Variant.Filled
                            theme: dialogTheme
                        }
                        
                        AppTextField {
                            Layout.fillWidth: true
                            label: "Required Field"
                            emoji: "⚠️"
                            placeholderText: "Required field"
                            required: true
                            clearable: true
                            variant: AppTextField.Variant.Outlined
                            theme: dialogTheme
                        }
                        
                        AppTextField {
                            Layout.fillWidth: true
                            label: "Error State"
                            emoji: "🚫"
                            placeholderText: "Invalid input"
                            errorText: "This field has an error"
                            text: "Invalid"
                            variant: AppTextField.Variant.Filled
                            theme: dialogTheme
                        }
                        
                        AppTextField {
                            Layout.fillWidth: true
                            label: "Underlined Style"
                            emoji: "📄"
                            placeholderText: "Minimal style"
                            variant: AppTextField.Variant.Underlined
                            theme: dialogTheme
                        }
                        
                        AppTextField {
                            Layout.fillWidth: true
                            label: "With Icons"
                            emoji: "🔍"
                            trailingEmoji: "📂"
                            placeholderText: "Search files"
                            clearable: true
                            variant: AppTextField.Variant.Filled
                            theme: dialogTheme
                        }
                    }
                }
            }
            
            // ComboBox section
            AppCard {
                Layout.fillWidth: true
                variant: AppCard.Variant.Elevated
                emoji: "📋"
                title: "Combo Boxes"
                subtitle: "Dropdown selection components"
                theme: showcase.theme
                
                content: Component {
                    RowLayout {
                        spacing: contentPadding
                        
                        property int contentPadding: dialogTheme.spacing.lg
                        
                        AppComboBox {
                            Layout.preferredWidth: 200
                            label: "Protocol"
                            emoji: "🔗"
                            model: [
                                {text: "🌐 REST", value: "REST", emoji: "🌐"},
                                {text: "⚡ gRPC", value: "gRPC", emoji: "⚡"},
                                {text: "🔌 WebSocket", value: "WebSocket", emoji: "🔌"},
                                {text: "📡 ZeroMQ", value: "ZeroMQ", emoji: "📡"}
                            ]
                            theme: dialogTheme
                        }
                        
                        AppComboBox {
                            Layout.preferredWidth: 150
                            label: "HTTP Method"
                            emoji: "📝"
                            model: [
                                {text: "GET", emoji: "📥"},
                                {text: "POST", emoji: "📤"},
                                {text: "PUT", emoji: "✏️"},
                                {text: "DELETE", emoji: "🗑️"},
                                {text: "PATCH", emoji: "🔧"}
                            ]
                            theme: dialogTheme
                        }
                        
                        AppComboBox {
                            Layout.preferredWidth: 120
                            label: "Size"
                            emoji: "📏"
                            size: AppComboBox.Size.Small
                            model: ["Small", "Medium", "Large"]
                            theme: dialogTheme
                        }
                    }
                }
            }
            
            // Cards section
            AppCard {
                Layout.fillWidth: true
                variant: AppCard.Variant.Elevated
                emoji: "🃏"
                title: "Card Variants"
                subtitle: "Different card styles and sizes"
                theme: showcase.theme
                
                content: Component {
                    GridLayout {
                        columns: 3
                        rowSpacing: contentPadding
                        columnSpacing: contentPadding
                        
                        property int contentPadding: dialogTheme.spacing.md
                        
                        AppCard {
                            Layout.preferredWidth: 180
                            Layout.preferredHeight: 120
                            variant: AppCard.Variant.Elevated
                            size: AppCard.Size.Small
                            emoji: "🎯"
                            title: "Elevated Card"
                            subtitle: "With shadow"
                            interactive: true
                            theme: dialogTheme
                        }
                        
                        AppCard {
                            Layout.preferredWidth: 180
                            Layout.preferredHeight: 120
                            variant: AppCard.Variant.Outlined
                            size: AppCard.Size.Small
                            emoji: "📋"
                            title: "Outlined Card"
                            subtitle: "With border"
                            interactive: true
                            theme: dialogTheme
                        }
                        
                        AppCard {
                            Layout.preferredWidth: 180
                            Layout.preferredHeight: 120
                            variant: AppCard.Variant.Filled
                            size: AppCard.Size.Small
                            emoji: "🎨"
                            title: "Filled Card"
                            subtitle: "With background"
                            interactive: true
                            selected: true
                            theme: dialogTheme
                        }
                    }
                }
            }
            
            // Dialog demo section
            AppCard {
                Layout.fillWidth: true
                variant: AppCard.Variant.Elevated
                emoji: "💬"
                title: "Dialog Demo"
                subtitle: "Click to open different dialog types"
                theme: showcase.theme
                
                content: Component {
                    RowLayout {
                        spacing: contentPadding
                        
                        property int contentPadding: dialogTheme.spacing.md
                        
                        AppButton {
                            text: "Modal Dialog"
                            emoji: "🪟"
                            variant: AppButton.Variant.Primary
                            onClicked: modalDialog.open()
                            theme: dialogTheme
                        }
                        
                        AppButton {
                            text: "Sheet Dialog"
                            emoji: "📄"
                            variant: AppButton.Variant.Secondary
                            onClicked: sheetDialog.open()
                            theme: dialogTheme
                        }
                        
                        AppButton {
                            text: "Popover"
                            emoji: "💭"
                            variant: AppButton.Variant.Outline
                            onClicked: popoverDialog.open()
                            theme: dialogTheme
                        }
                    }
                }
            }
        }
    }
    
    // Dialog examples
    AppDialog {
        id: modalDialog
        variant: AppDialog.Variant.Modal
        size: AppDialog.Size.Medium
        emoji: "🪟"
        dialogTitle: "Modal Dialog"
        dialogSubtitle: "This is a modal dialog example"
        theme: showcase.theme
        
        contentComponent: Component {
            Column {
                spacing: contentPadding
                width: parent.width
                
                Text {
                    width: parent.width
                    text: "This is a modal dialog with custom content. It blocks interaction with the background until closed."
                    wrapMode: Text.WordWrap
                    color: dialogTheme.colors.surfaceText
                }
                
                AppTextField {
                    width: parent.width
                    label: "Example Field"
                    emoji: "✏️"
                    placeholderText: "Type something"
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
                    onClicked: modalDialog.close()
                    theme: dialogTheme
                }
                
                AppButton {
                    text: "Save"
                    emoji: "💾"
                    variant: AppButton.Variant.Primary
                    onClicked: modalDialog.close()
                    theme: dialogTheme
                }
            }
        }
    }
    
    AppDialog {
        id: sheetDialog
        variant: AppDialog.Variant.Sheet
        size: AppDialog.Size.Medium
        emoji: "📄"
        dialogTitle: "Bottom Sheet"
        dialogSubtitle: "Slides up from bottom"
        theme: showcase.theme
        
        contentComponent: Component {
            Text {
                text: "This is a bottom sheet dialog that slides up from the bottom of the screen."
                wrapMode: Text.WordWrap
                color: dialogTheme.colors.surfaceText
            }
        }
    }
    
    AppDialog {
        id: popoverDialog
        variant: AppDialog.Variant.Popover
        size: AppDialog.Size.Small
        emoji: "💭"
        dialogTitle: "Popover"
        theme: showcase.theme
        
        contentComponent: Component {
            Text {
                text: "Small popover for quick actions or information."
                wrapMode: Text.WordWrap
                color: dialogTheme.colors.surfaceText
            }
        }
    }
}
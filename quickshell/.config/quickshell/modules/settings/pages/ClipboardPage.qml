pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

ColumnLayout {
    id: root

    readonly property int buttonSize: Config.fontSizeIconSmall + Config.padding * 2
    // Clear asks for a second click
    property bool confirmingClear: false

    spacing: Config.spacing * 3

    // For the entry count
    Component.onCompleted: ClipboardService.refresh()

    SettingsGroup {
        title: I18n.tr("History")

        ToggleRow {
            label: I18n.tr("Save images")
            description: I18n.tr("Keep copied images and screenshots too; off stores text only")
            path: "clipboard.storeImages"
        }

        StepperRow {
            label: I18n.tr("Entries kept")
            description: I18n.tr("The oldest are dropped as new ones come in")
            path: "clipboard.maxItems"
            values: [100, 250, 500, 750, 1000, 2000]
        }
    }

    SettingsGroup {
        title: I18n.tr("Privacy")

        ToggleRow {
            label: I18n.tr("Pause the history")
            description: I18n.tr("Copies are not stored until this is turned off")
            path: "clipboard.pause"
        }

        ToggleRow {
            label: I18n.tr("Skip sensitive copies")
            description: I18n.tr("Password managers can mark a copy as secret; it never reaches the history")
            path: "clipboard.skipSensitive"
        }

        TextFieldRow {
            label: I18n.tr("Ignored apps")
            description: I18n.tr("Window classes, separated by commas; their copies are not stored")
            path: "clipboard.ignoreApps"
            fieldWidth: Config.fontSizeNormal * 20
            placeholder: I18n.tr("KeePassXC, Bitwarden, 1Password")
        }
    }

    SettingsGroup {
        title: I18n.tr("Snippets")

        SettingRow {
            label: I18n.tr("Save the clipboard")
            description: I18n.tr("Keep the current selection as a reusable snippet, found with # in the launcher")
            path: ""

            ActionButton {
                icon: "󰅍"
                text: I18n.tr("Save")
                size: root.buttonSize
                baseColor: Config.accentColor
                hoverColor: Qt.lighter(Config.accentColor, 1.1)
                textColor: Config.textReverseColor
                onClicked: SnippetService.addFromClipboard()
            }
        }

        Repeater {
            model: SnippetService.snippets

            SettingRow {
                required property var modelData

                label: modelData.name
                description: modelData.text.length > 100 ? modelData.text.slice(0, 100) + "…" : modelData.text

                leading: Text {
                    text: "󰅍"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.accentColor
                }

                ActionButton {
                    icon: "󰆏"
                    size: root.buttonSize
                    baseColor: Config.surface1Color
                    onClicked: SnippetService.copy(modelData)
                }

                ActionButton {
                    icon: "󰆴"
                    size: root.buttonSize
                    baseColor: Config.surface1Color
                    textColor: Config.errorColor
                    onClicked: SnippetService.remove(modelData.id)
                }
            }
        }

        SettingRow {
            visible: SnippetService.snippets.length === 0
            label: I18n.tr("No snippet yet")
            description: I18n.tr("Copy something, then Save; it will be listed here and in the launcher")
            path: ""
        }
    }

    SettingsGroup {
        title: I18n.tr("Data")

        SettingRow {
            id: openRow

            label: I18n.tr("Clipboard history")
            description: {
                if (ClipboardService.missing)
                    return I18n.tr("cliphist isn't installed");
                if (!ClipboardService.loaded)
                    return I18n.tr("Reading…");
                const count = ClipboardService.entries.length;
                return I18n.trn("%n entry · opens with Super + V", "%n entries · opens with Super + V", count);
            }

            ActionButton {
                icon: "\u{f014d}"
                text: I18n.tr("Open")
                size: root.buttonSize
                baseColor: openRow.controlColor
                onClicked: {
                    SettingsService.close();
                    LauncherService.showMode("clipboard");
                }
            }
        }

        SettingRow {
            id: clearRow

            label: I18n.tr("Clear history")
            description: root.confirmingClear ? I18n.tr("Click again to delete every entry") : I18n.tr("Deletes everything saved, text and images")
            enabled: ClipboardService.entries.length > 0

            ActionButton {
                icon: "\u{f01b4}"
                text: root.confirmingClear ? I18n.tr("Delete all") : I18n.tr("Clear")
                size: root.buttonSize
                baseColor: root.confirmingClear ? Config.errorColor : clearRow.controlColor
                hoverColor: root.confirmingClear ? Qt.lighter(Config.errorColor, 1.1) : Config.surface3Color
                textColor: root.confirmingClear ? Config.textReverseColor : Config.textColor
                onClicked: {
                    if (!root.confirmingClear) {
                        root.confirmingClear = true;
                        confirmTimer.restart();
                        return;
                    }
                    root.confirmingClear = false;
                    ClipboardService.wipe();
                }
            }
        }
    }

    Timer {
        id: confirmTimer
        interval: 4000
        onTriggered: root.confirmingClear = false
    }
}

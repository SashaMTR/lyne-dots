pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

// Local reminders: a title and a local date/time, stored in state.json and
// delivered by ReminderService. No cloud, no calendar account.
ColumnLayout {
    id: root

    spacing: Config.spacing * 3

    SettingsGroup {
        title: I18n.tr("New reminder")

        SettingRow {
            label: I18n.tr("Title")
            description: I18n.tr("What should the notification say?")
            path: ""

            QsTextField {
                id: titleField
                Layout.preferredWidth: Config.fontSizeNormal * 18
                placeholder: I18n.tr("Dentist, revision, call…")
            }
        }

        SettingRow {
            label: I18n.tr("When")
            description: I18n.tr("Local time, format YYYY-MM-DD HH:MM")
            path: ""

            QsTextField {
                id: whenField
                Layout.preferredWidth: Config.fontSizeNormal * 12
                placeholder: "2026-12-10 14:00"
            }
        }

        SettingRow {
            label: I18n.tr("Add")
            description: ReminderService.lastError !== "" ? ReminderService.lastError : I18n.tr("The reminder appears in the list below")
            descriptionColor: ReminderService.lastError !== "" ? Config.errorColor : Config.subtextColor
            path: ""

            ActionButton {
                icon: "󰐕"
                text: I18n.tr("Add")
                baseColor: Config.accentColor
                hoverColor: Qt.lighter(Config.accentColor, 1.1)
                textColor: Config.textReverseColor
                onClicked: {
                    if (ReminderService.add(titleField.text, whenField.text)) {
                        titleField.text = "";
                        whenField.text = "";
                    }
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("Upcoming")
        visible: ReminderService.upcoming.length > 0

        Repeater {
            model: ReminderService.upcoming

            SettingRow {
                required property var modelData

                label: modelData.title
                description: ReminderService.formatAt(modelData.at)

                leading: Text {
                    text: "󰃰"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.accentColor
                }

                ActionButton {
                    icon: "󰆴"
                    text: I18n.tr("Delete")
                    textColor: Config.errorColor
                    onClicked: ReminderService.remove(modelData.id)
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("Past")
        visible: ReminderService.past.length > 0

        Repeater {
            model: ReminderService.past

            SettingRow {
                required property var modelData

                label: modelData.title
                description: ReminderService.formatAt(modelData.at)

                leading: Text {
                    text: modelData.notified ? "󰄬" : "󰃰"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.subtextColor
                }

                ActionButton {
                    icon: "󰆴"
                    text: I18n.tr("Delete")
                    textColor: Config.errorColor
                    onClicked: ReminderService.remove(modelData.id)
                }
            }
        }
    }

    SettingRow {
        visible: ReminderService.reminders.length === 0
        label: I18n.tr("No reminders")
        description: I18n.tr("Add one above; the shell notifies you at the chosen time")
        path: ""
    }
}

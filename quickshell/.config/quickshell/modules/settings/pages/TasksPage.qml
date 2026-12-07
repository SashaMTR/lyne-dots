pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

ColumnLayout {
    id: root

    spacing: Config.spacing * 3

    SettingsGroup {
        title: I18n.tr("New task")

        SettingRow {
            label: I18n.tr("Title")
            description: I18n.tr("What needs doing?")
            path: ""

            QsTextField {
                id: titleField
                Layout.preferredWidth: Config.fontSizeNormal * 18
                placeholder: I18n.tr("Revision, admin, call…")
            }
        }

        SettingRow {
            label: I18n.tr("Due")
            description: I18n.tr("Optional, local time YYYY-MM-DD HH:MM")
            path: ""

            QsTextField {
                id: dueField
                Layout.preferredWidth: Config.fontSizeNormal * 12
                placeholder: "2026-12-10 14:00"
            }

            ActionButton {
                icon: "󰐕"
                text: I18n.tr("Add")
                baseColor: Config.accentColor
                hoverColor: Qt.lighter(Config.accentColor, 1.1)
                textColor: Config.textReverseColor
                onClicked: {
                    if (TasksService.add(titleField.text, dueField.text)) {
                        titleField.text = "";
                        dueField.text = "";
                    }
                }
            }
        }

        InfoRow {
            visible: TasksService.lastError !== ""
            label: TasksService.lastError
            value: ""
        }
    }

    SettingsGroup {
        title: I18n.tr("To do")
        visible: TasksService.open.length > 0

        Repeater {
            model: TasksService.open

            SettingRow {
                required property var modelData

                label: modelData.title
                description: modelData.at > 0 ? TasksService.formatAt(modelData.at) : I18n.tr("No due date")
                descriptionColor: modelData.at > 0 && modelData.at < Date.now() ? Config.errorColor : Config.subtextColor

                leading: Text {
                    text: "󰄱"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.subtextColor
                }

                QsSwitch {
                    checked: false
                    onToggled: TasksService.toggle(modelData.id)
                }

                ActionButton {
                    icon: "󰆴"
                    textColor: Config.errorColor
                    onClicked: TasksService.remove(modelData.id)
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("Done")
        visible: TasksService.done.length > 0

        Repeater {
            model: TasksService.done

            SettingRow {
                required property var modelData

                label: modelData.title
                description: modelData.at > 0 ? TasksService.formatAt(modelData.at) : I18n.tr("Done")

                leading: Text {
                    text: "󰄬"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.successColor
                }

                QsSwitch {
                    checked: true
                    onToggled: TasksService.toggle(modelData.id)
                }

                ActionButton {
                    icon: "󰆴"
                    textColor: Config.errorColor
                    onClicked: TasksService.remove(modelData.id)
                }
            }
        }
    }

    SettingRow {
        visible: TasksService.tasks.length === 0
        label: I18n.tr("No task")
        description: I18n.tr("Add one above; the shell notifies you when it is due")
        path: ""
    }
}

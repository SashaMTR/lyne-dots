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
        title: I18n.tr("New note")

        SettingRow {
            label: I18n.tr("Note")
            description: I18n.tr("Short text, copied from the launcher's \" mode")
            path: ""

            QsTextField {
                id: noteField
                Layout.preferredWidth: Config.fontSizeNormal * 22
                placeholder: I18n.tr("Something to remember…")
                onAccepted: {
                    NotesService.add(noteField.text);
                    noteField.text = "";
                }
            }

            ActionButton {
                icon: "󰐕"
                text: I18n.tr("Add")
                baseColor: Config.accentColor
                hoverColor: Qt.lighter(Config.accentColor, 1.1)
                textColor: Config.textReverseColor
                onClicked: {
                    NotesService.add(noteField.text);
                    noteField.text = "";
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("Notes")
        visible: NotesService.notes.length > 0

        Repeater {
            model: NotesService.notes

            SettingRow {
                required property var modelData

                label: modelData.text.length > 70 ? modelData.text.slice(0, 70) + "…" : modelData.text
                description: Qt.formatDateTime(new Date(modelData.created), "yyyy-MM-dd HH:mm")

                leading: Text {
                    text: "󰎞"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.accentColor
                }

                ActionButton {
                    icon: "󰆏"
                    onClicked: NotesService.copy(modelData)
                }

                ActionButton {
                    icon: "󰆴"
                    textColor: Config.errorColor
                    onClicked: NotesService.remove(modelData.id)
                }
            }
        }
    }

    SettingRow {
        visible: NotesService.notes.length === 0
        label: I18n.tr("No note")
        description: I18n.tr("Add one above, or use Save clipboard as note in the launcher")
        path: ""
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

// Save and restore the windows of a session. The layout stores each window's
// class, title and workspace; restoring moves matching windows and launches
// missing apps from their desktop entry.
ColumnLayout {
    id: root

    spacing: Config.spacing * 3

    SettingsGroup {
        title: I18n.tr("Save the current session")

        SettingRow {
            label: I18n.tr("Name")
            description: I18n.tr("Leave empty for Session 1, Session 2…")
            path: ""

            QsTextField {
                id: nameField
                Layout.preferredWidth: Config.fontSizeNormal * 16
                placeholder: I18n.tr("Work, evening, project…")
            }
        }

        SettingRow {
            label: I18n.tr("Save")
            description: SessionLayoutService.lastError !== "" ? SessionLayoutService.lastError : I18n.tr("Stores the class and workspace of every open window")
            descriptionColor: SessionLayoutService.lastError !== "" ? Config.errorColor : Config.subtextColor
            path: ""

            ActionButton {
                icon: "󰆓"
                text: I18n.tr("Save session")
                baseColor: Config.accentColor
                hoverColor: Qt.lighter(Config.accentColor, 1.1)
                textColor: Config.textReverseColor
                onClicked: {
                    SessionLayoutService.save(nameField.text);
                    nameField.text = "";
                }
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("Saved sessions")
        visible: SessionLayoutService.layouts.length > 0

        Repeater {
            model: SessionLayoutService.layouts

            SettingRow {
                required property var modelData

                label: modelData.name
                description: I18n.trn("%n window", "%n windows", modelData.windows.length) + " · " + Qt.formatDateTime(new Date(modelData.created), "yyyy-MM-dd HH:mm")

                leading: Text {
                    text: "󰆓"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIcon
                    color: Config.accentColor
                }

                ActionButton {
                    icon: "󰑮"
                    text: I18n.tr("Restore")
                    onClicked: SessionLayoutService.restore(modelData.id)
                }

                ActionButton {
                    icon: "󰆴"
                    text: I18n.tr("Delete")
                    textColor: Config.errorColor
                    onClicked: SessionLayoutService.remove(modelData.id)
                }
            }
        }
    }

    SettingRow {
        visible: SessionLayoutService.layouts.length === 0
        label: I18n.tr("No saved session")
        description: I18n.tr("Arrange your windows, then Save session; restore it from here or the launcher")
        path: ""
    }

    Text {
        Layout.fillWidth: true
        visible: SessionLayoutService.lastMessage !== "" || SessionLayoutService.lastError !== ""
        text: SessionLayoutService.lastError !== "" ? SessionLayoutService.lastError : SessionLayoutService.lastMessage
        wrapMode: Text.WordWrap
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: SessionLayoutService.lastError !== "" ? Config.errorColor : Config.successColor
    }
}

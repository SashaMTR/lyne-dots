pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Desktop agenda: the next reminders and open tasks, with the current date.
Card {
    id: root

    readonly property var nextReminders: ReminderService.upcoming.slice(0, 2)
    readonly property var nextTasks: TasksService.open.slice(0, 2)
    readonly property bool hasItems: root.nextReminders.length + root.nextTasks.length > 0

    implicitWidth: Config.fontSizeNormal * 23
    color: WidgetTheme.current.background
    border.width: WidgetTheme.current.borderWidth
    border.color: WidgetTheme.current.borderColor
    radius: WidgetTheme.current.radius

    MouseArea {
        parent: root
        z: -1
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: SettingsService.open("reminders")
    }

    CardHeader {
        icon: "󰃭"
        title: I18n.tr("Agenda")
        subtitle: I18n.capitalize(TimeService.format(I18n.trc("date format", "dddd, d MMMM")))
    }

    Repeater {
        model: root.nextReminders

        RowLayout {
            id: reminderRow

            required property var modelData

            Layout.fillWidth: true
            spacing: Config.padding + 2

            Text {
                text: "󰃰"
                font.family: Config.font
                font.pixelSize: Config.fontSizeIconSmall
                color: Config.accentColor
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: reminderRow.modelData.title
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    font.bold: true
                    color: Config.textColor
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: ReminderService.formatAt(reminderRow.modelData.at)
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall - 2
                    color: Config.subtextColor
                    elide: Text.ElideRight
                }
            }
        }
    }

    Repeater {
        model: root.nextTasks

        RowLayout {
            id: taskRow

            required property var modelData

            Layout.fillWidth: true
            spacing: Config.padding + 2

            Text {
                text: "󰄱"
                font.family: Config.font
                font.pixelSize: Config.fontSizeIconSmall
                color: Config.warningColor
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: taskRow.modelData.title
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    font.bold: true
                    color: Config.textColor
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: taskRow.modelData.at > 0 ? TasksService.formatAt(taskRow.modelData.at) : I18n.tr("No due date")
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall - 2
                    color: taskRow.modelData.at > 0 && taskRow.modelData.at < Date.now() ? Config.errorColor : Config.subtextColor
                    elide: Text.ElideRight
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: !root.hasItems
        text: I18n.tr("Nothing scheduled")
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.subtextColor
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Desktop notes: the newest notes, edited in Settings › Notes.
Card {
    id: root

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
        onClicked: SettingsService.open("notes")
    }

    CardHeader {
        icon: "󰎞"
        title: I18n.tr("Notes")
        subtitle: NotesService.notes.length + " " + I18n.tr("notes")
    }

    Repeater {
        model: NotesService.notes.slice(0, 3)

        ColumnLayout {
            id: noteRow

            required property var modelData

            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: noteRow.modelData.text
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.textColor
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: Qt.formatDateTime(new Date(noteRow.modelData.created), "dd/MM HH:mm")
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall - 2
                color: Config.subtextColor
                elide: Text.ElideRight
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: NotesService.notes.length === 0
        text: I18n.tr("No notes")
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.subtextColor
    }
}

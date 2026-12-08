pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.services
import "../../components/"

// Desktop now-playing card: cover, title/artist, current lyric and progress.
Card {
    id: root

    readonly property var currentLyric: LyricsService.synced && LyricsService.currentIndex >= 0 ? (LyricsService.lines[LyricsService.currentIndex]?.text ?? "") : ""

    implicitWidth: Config.fontSizeNormal * 23
    color: WidgetTheme.current.background
    border.width: WidgetTheme.current.borderWidth
    border.color: WidgetTheme.current.borderColor
    radius: WidgetTheme.current.radius

    Watcher {
        service: LyricsService
        active: root.visible && MprisService.hasPlayer
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        ClippingRectangle {
            Layout.preferredWidth: Config.fontSizeNormal * 3.6
            Layout.preferredHeight: Layout.preferredWidth
            radius: Config.radius

            Image {
                anchors.fill: parent
                source: MprisService.artUrl
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(width * 2, height * 2)
                asynchronous: true
            }

            Text {
                anchors.centerIn: parent
                visible: MprisService.artUrl === ""
                text: "󰝚"
                font.family: Config.font
                font.pixelSize: Config.fontSizeIcon
                color: Config.subtextColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: MprisService.title || I18n.tr("Media")
                elide: Text.ElideRight
                font.family: Config.font
                font.pixelSize: Config.fontSizeNormal
                font.bold: true
                color: Config.textColor
            }

            Text {
                Layout.fillWidth: true
                text: MprisService.artist && MprisService.artist !== "Unknown" ? MprisService.artist : MprisService.album // i18n-ignore
                elide: Text.ElideRight
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: root.currentLyric !== "" ? root.currentLyric : MprisService.album
        elide: Text.ElideRight
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        font.italic: root.currentLyric !== ""
        color: root.currentLyric !== "" ? WidgetTheme.current.accent : Config.subtextColor
    }

    Item {
        Layout.fillWidth: true
        Layout.preferredHeight: 3

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Qt.alpha(Config.textColor, 0.14)

            Rectangle {
                width: parent.width * (MprisService.length > 0 ? Math.min(1, MprisService.position / MprisService.length) : 0)
                height: parent.height
                radius: parent.radius
                color: WidgetTheme.current.accent
            }
        }
    }
}

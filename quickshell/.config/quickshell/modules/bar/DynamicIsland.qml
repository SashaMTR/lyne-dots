pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import "../../components/"

// Contextual island for the bar center: the clock when idle, expanding to
// media, notifications and volume when clicked.
BarButton {
    id: root

    property bool expanded: false
    readonly property string screenName: QsWindow.window?.screen?.name ?? ""
    readonly property bool playing: MprisService.hasPlayer && MprisService.isPlaying

    active: expanded
    contentItem: content
    onClicked: {
        expanded = !expanded;
        if (expanded)
            collapse.restart();
    }
    onRightClicked: DashboardService.toggle("", screenName)

    Timer {
        id: collapse
        interval: 12000
        onTriggered: root.expanded = false
    }

    RowLayout {
        id: content
        spacing: Config.padding

        Text {
            text: TimeService.format("hh:mm")
            font.family: Config.font
            font.pixelSize: Config.fontSizeNormal
            font.bold: true
            color: root.active ? Config.accentColor : Config.textColor
        }

        Text {
            visible: !root.expanded
            text: TimeService.format(I18n.trc("date format", "ddd, dd MMM"))
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
        }

        Rectangle {
            visible: root.playing && !root.expanded
            implicitWidth: Math.round(Config.padding * 1.2)
            implicitHeight: implicitWidth
            radius: width / 2
            color: Config.accentColor
        }

        RowLayout {
            visible: root.expanded
            spacing: Config.padding

            Text {
                text: MprisService.hasPlayer ? (MprisService.title || I18n.tr("Media")) : I18n.tr("No media")
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.textColor
                elide: Text.ElideRight
                Layout.maximumWidth: Config.fontSizeNormal * 16
            }

            Text {
                visible: NotificationService.count > 0
                text: "󰂚 " + NotificationService.count
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.warningColor
            }

            Text {
                text: AudioService.percentage + "%"
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }
        }
    }
}

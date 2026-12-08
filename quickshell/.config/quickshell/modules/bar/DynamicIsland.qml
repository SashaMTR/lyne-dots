pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import "../../components/"

// Contextual island for the bar center: the clock when idle, expanding to
// media, notifications, lyrics and volume when clicked. A new notification
// opens it for a few seconds on its own.
BarButton {
    id: root

    property bool expanded: false
    // Expanded by an arriving notification, not by a click
    property bool notificationPulse: false
    property int lastCount: NotificationService.count
    property bool ready: false

    readonly property string screenName: QsWindow.window?.screen?.name ?? ""
    readonly property bool playing: MprisService.hasPlayer && MprisService.isPlaying
    readonly property var latest: NotificationService.list.length > 0 ? NotificationService.list[0] : null
    readonly property bool showLyrics: Config.barIslandLyrics && playing && !notificationPulse && LyricsService.synced && LyricsService.currentIndex >= 0
    readonly property string lyricText: showLyrics ? (LyricsService.lines[LyricsService.currentIndex]?.text ?? "") : ""
    readonly property bool showNotification: notificationPulse && latest !== null

    active: expanded
    contentItem: content
    // A little more room than the other bar buttons: the clock and its date
    // sit in a pill of their own, and the rounded ends were clipping them.
    implicitWidth: (contentItem?.implicitWidth ?? 0) + Config.padding * 4
    onClicked: {
        notificationPulse = false;
        expanded = !expanded;
        if (expanded)
            collapse.restart();
    }
    onRightClicked: DashboardService.toggle("", screenName)

    Component.onCompleted: {
        lastCount = NotificationService.count;
        ready = true;
    }

    Connections {
        target: NotificationService

        function onCountChanged(): void {
            const count = NotificationService.count;
            if (!root.ready) {
                root.lastCount = count;
                return;
            }
            if (count > root.lastCount && Config.barIslandNotifications && !NotificationService.dndEnabled && !root.expanded) {
                root.notificationPulse = true;
                root.expanded = true;
                pulseTimer.restart();
            }
            root.lastCount = count;
        }
    }

    // Lyrics are only looked up while the island is open and something plays
    Watcher {
        service: LyricsService
        active: root.expanded && root.playing
    }

    Timer {
        id: collapse
        interval: 12000
        onTriggered: root.expanded = false
    }

    Timer {
        id: pulseTimer
        interval: 5000
        onTriggered: {
            if (!root.notificationPulse)
                return;
            root.notificationPulse = false;
            root.expanded = false;
        }
    }

    function plain(text): string {
        return String(text ?? "").replace(/<[^>]*>/g, "").trim();
    }

    RowLayout {
        id: content
        anchors.centerIn: parent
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

            // Notification ticker
            Text {
                visible: root.showNotification
                text: "󰂚"
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.warningColor
            }

            Text {
                visible: root.showNotification
                Layout.maximumWidth: Config.fontSizeNormal * 19
                text: root.plain(root.latest?.summary || root.latest?.body || "")
                elide: Text.ElideRight
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                font.bold: true
                color: Config.textColor
            }

            // Current lyric line
            Text {
                visible: root.showLyrics && !root.showNotification
                text: "󰝚"
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.accentColor
            }

            Text {
                visible: root.showLyrics && !root.showNotification
                Layout.maximumWidth: Config.fontSizeNormal * 20
                text: root.lyricText
                elide: Text.ElideRight
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                font.italic: true
                color: Config.textColor
            }

            // Media fallback
            Text {
                visible: !root.showNotification && !root.showLyrics
                Layout.maximumWidth: Config.fontSizeNormal * 16
                text: MprisService.hasPlayer ? (MprisService.title || I18n.tr("Media")) : I18n.tr("No media")
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.textColor
                elide: Text.ElideRight
            }

            Text {
                visible: NotificationService.count > 0 && !root.showNotification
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

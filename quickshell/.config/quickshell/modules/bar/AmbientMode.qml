pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.services
import "../../components/"
import "../dashboard/"

// Ambient now-playing screen: blurred cover, spectrum ring around the art,
// synced lyric, clock and transport. Escape leaves; Space toggles playback.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: overlay

            required property var modelData

            screen: modelData
            visible: AmbientService.visible && (Hyprland.focusedMonitor?.name ?? "") === modelData.name
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "#08080c"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "qs_ambient"

            readonly property color fg: "#f5f5f7"
            readonly property color sub: Qt.rgba(1, 1, 1, 0.65)
            readonly property var lyricLine: LyricsService.synced && LyricsService.currentIndex >= 0 ? (LyricsService.lines[LyricsService.currentIndex]?.text ?? "") : ""
            readonly property var nextLine: LyricsService.synced && LyricsService.currentIndex + 1 < LyricsService.lines.length ? (LyricsService.lines[LyricsService.currentIndex + 1]?.text ?? "") : ""

            onVisibleChanged: {
                if (visible)
                    keyCatcher.forceActiveFocus();
            }

            Watcher {
                service: CavaService
                active: overlay.visible && MprisService.anyPlaying
            }

            Watcher {
                service: LyricsService
                active: overlay.visible
            }

            Item {
                id: keyCatcher

                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        AmbientService.close();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Space) {
                        MprisService.playPause();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Right) {
                        MprisService.next();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Left) {
                        MprisService.previous();
                        event.accepted = true;
                    }
                }
            }

            CoverBackdrop {
                anchors.fill: parent
                radius: 0
            }

            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.45)
            }

            Rectangle {
                anchors.fill: parent
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.18) }
                    GradientStop { position: 0.55; color: "transparent" }
                    GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.52) }
                }
            }

            // Big clock, top center
            Column {
                anchors.top: parent.top
                anchors.topMargin: Config.fontSizeNormal * 3
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 0

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: TimeService.format("hh:mm")
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIconLarge * 2
                    font.bold: true
                    color: overlay.fg
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: TimeService.format(I18n.trc("date format", "dddd dd MMMM"))
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: overlay.sub
                }
            }

            Column {
                anchors.centerIn: parent
                width: Math.min(parent.width - Config.spacing * 12, Config.fontSizeNormal * 52)
                spacing: Config.spacing * 1.5

                CoverVisualizer {
                    anchors.horizontalCenter: parent.horizontalCenter
                    coverSize: Config.fontSizeNormal * 18
                    ring: Config.spacing * 4
                    running: overlay.visible && MprisService.anyPlaying

                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Config.radiusLarge
                        color: Config.surface1Color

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
                            font.pixelSize: Config.fontSizeIconLarge * 2
                            color: Config.subtextColor
                        }
                    }
                }

                Text {
                    width: parent.width
                    text: MprisService.hasPlayer ? (MprisService.title || I18n.tr("Media")) : I18n.tr("Nothing playing")
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIconLarge
                    font.bold: true
                    color: overlay.fg
                }

                Text {
                    width: parent.width
                    text: MprisService.hasPlayer ? (MprisService.artist || "") : ""
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeNormal
                    color: overlay.sub
                }

                Item {
                    width: parent.width
                    height: Config.fontSizeNormal * 3.5

                    Text {
                        id: lyric

                        anchors.centerIn: parent
                        width: parent.width
                        text: overlay.lyricLine !== "" ? overlay.lyricLine : (MprisService.hasPlayer ? (MprisService.album || "") : "")
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeLarge + 2
                        font.italic: overlay.lyricLine !== ""
                        color: Config.accentColor
                    }
                }

                Text {
                    width: parent.width
                    visible: overlay.nextLine !== ""
                    text: overlay.nextLine
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: overlay.sub
                }

                Item {
                    width: Math.min(parent.width, Config.fontSizeNormal * 34)
                    height: Config.padding * 2
                    anchors.horizontalCenter: parent.horizontalCenter

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: Math.max(3, Math.round(Config.padding / 2))
                        radius: height / 2
                        color: Qt.alpha(overlay.fg, 0.18)

                        Rectangle {
                            width: parent.width * (MprisService.length > 0 ? Math.min(1, MprisService.position / MprisService.length) : 0)
                            height: parent.height
                            radius: parent.radius
                            color: Config.accentColor
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: MprisService.canSeek && MprisService.length > 0
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => MprisService.setPosition((mouse.x / width) * MprisService.length)
                    }
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Config.spacing * 2

                    component Transport: Rectangle {
                        id: button

                        property string glyph
                        property bool big: false
                        signal clicked

                        width: big ? Config.fontSizeIconLarge * 2.4 : Config.fontSizeIconLarge * 1.7
                        height: width
                        radius: width / 2
                        color: big ? Config.accentColor : Qt.rgba(1, 1, 1, 0.16)
                        opacity: enabled ? 1 : 0.4

                        Text {
                            anchors.centerIn: parent
                            text: button.glyph
                            font.family: Config.font
                            font.pixelSize: button.big ? Config.fontSizeIconLarge : Config.fontSizeNormal
                            color: button.big ? Config.textReverseColor : overlay.fg
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: button.enabled
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: button.clicked()
                        }
                    }

                    Transport {
                        glyph: "󰒮"
                        enabled: MprisService.canPrevious
                        onClicked: MprisService.previous()
                    }

                    Transport {
                        big: true
                        glyph: MprisService.isPlaying ? "󰏤" : "󰐊"
                        enabled: MprisService.canToggle
                        onClicked: MprisService.playPause()
                    }

                    Transport {
                        glyph: "󰒭"
                        enabled: MprisService.canNext
                        onClicked: MprisService.next()
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: I18n.tr("Escape to leave · Space to play/pause")
                    font.family: Config.font
                    font.pixelSize: Math.round(Config.fontSizeSmall * 0.85)
                    color: Qt.alpha(overlay.sub, 0.9)
                }
            }
        }
    }
}

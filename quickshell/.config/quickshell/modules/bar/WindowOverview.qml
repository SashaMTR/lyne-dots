pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services

// Full-screen window exposé. Cards show a still preview of each window, its
// icon and title; click or arrow keys + Enter focuses one, Escape closes.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: overlay

            required property var modelData

            screen: modelData
            visible: WindowOverviewService.visible && (Hyprland.focusedMonitor?.name ?? "") === modelData.name
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: Qt.rgba(0, 0, 0, 0.74)
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "qs_window_overview"

            property int selected: 0
            readonly property var windows: Hyprland.toplevels.values.filter(t => t.address)

            function selector(address): string {
                return "address:0x" + String(address ?? "").replace(/^0x/, "");
            }

            function activate(index: int): void {
                const tl = windows[index];
                if (tl)
                    WindowOverviewService.focus(overlay.selector(tl.address));
                else
                    WindowOverviewService.close();
            }

            function move(delta: int): void {
                if (windows.length === 0)
                    return;
                selected = Math.max(0, Math.min(windows.length - 1, selected + delta));
            }

            Item {
                id: keyCatcher

                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        WindowOverviewService.close();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        overlay.activate(overlay.selected);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) {
                        overlay.move(1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) {
                        overlay.move(-1);
                        event.accepted = true;
                    }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Config.fontSizeNormal * 3
                spacing: Config.spacing * 2

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Config.spacing

                    Text {
                        Layout.fillWidth: true
                        text: I18n.tr("Windows")
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeIconLarge
                        font.bold: true
                        color: Config.textColor
                    }

                    Text {
                        text: overlay.windows.length
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeNormal
                        color: Config.subtextColor
                    }
                }

                Flickable {
                    id: flick

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: width
                    contentHeight: grid.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    readonly property int columns: Math.max(1, Math.floor(width / (Config.fontSizeNormal * 23)))
                    readonly property real cellWidth: (width - (columns - 1) * grid.spacing) / columns

                    Grid {
                        id: grid

                        width: flick.width
                        columns: flick.columns
                        spacing: Config.spacing * 1.5

                        Repeater {
                            model: overlay.windows

                            Rectangle {
                                id: card

                                required property var modelData
                                required property int index

                                readonly property string appId: modelData.wayland?.appId ?? ""
                                readonly property string icon: appId !== "" ? IconService.url(appId, "") : ""
                                readonly property bool selectedCard: index === overlay.selected

                                width: flick.cellWidth
                                height: Math.round(Config.fontSizeNormal * 13.5)
                                radius: Config.radiusLarge
                                color: selectedCard ? Config.surface2Color : Config.surface1Color
                                border.width: selectedCard ? 2 : 1
                                border.color: selectedCard ? Config.accentColor : Qt.alpha(Config.textColor, 0.08)
                                clip: true
                                scale: hover.hovered ? 1.015 : 1

                                Behavior on scale {
                                    NumberAnimation {
                                        duration: Config.animDurationShort
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                Behavior on color {
                                    enabled: !Config.themeTransitioning
                                    ColorAnimation {
                                        duration: Config.animDurationShort
                                    }
                                }

                                HoverHandler {
                                    id: hover
                                    cursorShape: Qt.PointingHandCursor
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Config.padding
                                    spacing: Math.round(Config.padding / 2)

                                    Item {
                                        id: preview

                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        clip: true

                                        Rectangle {
                                            anchors.fill: parent
                                            radius: Config.radius
                                            color: Qt.alpha(Config.textColor, 0.05)
                                        }

                                        Rectangle {
                                            anchors.centerIn: parent
                                            width: Config.fontSizeIconLarge * 2.4
                                            height: width
                                            radius: width / 2
                                            color: Qt.alpha(Config.textColor, 0.08)
                                            visible: !shot.hasContent
                                        }

                                        Image {
                                            anchors.centerIn: parent
                                            width: Config.fontSizeIconLarge * 1.6
                                            height: width
                                            source: card.icon
                                            fillMode: Image.PreserveAspectFit
                                            opacity: shot.hasContent ? 0 : 0.9
                                            asynchronous: true
                                        }

                                        ScreencopyView {
                                            id: shot

                                            anchors.centerIn: parent
                                            captureSource: overlay.visible ? (card.modelData.wayland ?? null) : null
                                            live: false
                                            constraintSize: Qt.size(preview.width, preview.height)
                                            width: implicitWidth
                                            height: implicitHeight
                                            opacity: hasContent ? 1 : 0

                                            Behavior on opacity {
                                                NumberAnimation {
                                                    duration: Config.animDuration
                                                }
                                            }
                                        }

                                        // A little shade, so the card edge stays readable
                                        // around bright windows
                                        Rectangle {
                                            anchors.fill: parent
                                            radius: Config.radius
                                            gradient: Gradient {
                                                GradientStop { position: 0.0; color: "transparent" }
                                                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.28) }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Math.round(Config.fontSizeNormal * 1.55)
                                        spacing: Config.spacing

                                        Image {
                                            Layout.preferredWidth: Config.fontSizeSmall + 4
                                            Layout.preferredHeight: Layout.preferredWidth
                                            source: card.icon
                                            fillMode: Image.PreserveAspectFit
                                            asynchronous: true
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: card.modelData.title || card.appId || I18n.tr("Window")
                                            elide: Text.ElideRight
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall
                                            font.bold: card.selectedCard
                                            color: Config.textColor
                                        }
                                    }
                                }

                                TapHandler {
                                    onTapped: overlay.activate(card.index)
                                }
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: overlay.windows.length === 0
                    text: I18n.tr("No windows")
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeLarge
                    color: Config.subtextColor
                }
            }
        }
    }
}

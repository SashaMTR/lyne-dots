pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services
import "../../components/"

// Full-screen window overview. Cards show the app icon and title; click or
// Enter focuses a window, Escape closes.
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
            color: Qt.rgba(0, 0, 0, 0.72)
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "qs_window_overview"

            property int selected: 0
            readonly property var windows: Hyprland.toplevels.values.filter(t => t.address)

            function activate(index: int): void {
                const tl = windows[index];
                if (!tl)
                    return;
                Hyprland.dispatch('hl.dsp.focus({ window = "address:' + tl.address + '" })');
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

                Text {
                    Layout.fillWidth: true
                    text: I18n.tr("Windows")
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIconLarge
                    font.bold: true
                    color: Config.textColor
                }

                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: width
                    contentHeight: grid.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    GridLayout {
                        id: grid

                        width: parent.width
                        columns: Math.max(2, Math.floor(width / (Config.fontSizeNormal * 18)))
                        columnSpacing: Config.spacing
                        rowSpacing: Config.spacing

                        Repeater {
                            model: overlay.windows

                            Rectangle {
                                id: card

                                required property var modelData
                                required property int index

                                readonly property string appId: modelData.wayland?.appId ?? ""
                                readonly property string icon: appId !== "" ? IconService.url(appId, "") : ""

                                Layout.fillWidth: true
                                implicitHeight: Config.fontSizeIconLarge * 2 + Config.padding * 4
                                radius: Config.radiusLarge
                                color: index === overlay.selected ? Config.surface2Color : Config.surface1Color
                                border.width: index === overlay.selected ? 2 : 0
                                border.color: Config.accentColor

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: Config.padding * 2
                                    spacing: Config.spacing

                                    Image {
                                        Layout.preferredWidth: Config.fontSizeIconLarge
                                        Layout.preferredHeight: Config.fontSizeIconLarge
                                        source: card.icon
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: modelData.title || card.appId || I18n.tr("Window")
                                        elide: Text.ElideRight
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeNormal
                                        font.bold: index === overlay.selected
                                        color: Config.textColor
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: overlay.activate(index)
                                    onEntered: overlay.selected = index
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services
import "../../components/"

// Alt+Tab window switcher: a compact list on the left and a still preview of
// the highlighted window on the right. Hold Alt and tap Tab to cycle; the
// release focuses the selection.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: overlay

            required property var modelData

            screen: modelData
            visible: WindowSwitcherService.visible && (Hyprland.focusedMonitor?.name ?? "") === modelData.name
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: Qt.rgba(0, 0, 0, 0.46)
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "qs_window_switcher"

            property int selected: 0
            // Assigned on selection changes: a binding through the array
            // index lagged one step behind the list highlight
            property var currentWindow: null
            readonly property var windows: Hyprland.toplevels.values.filter(t => t.address).slice().sort((a, b) => {
                const wa = a.workspace?.id ?? 0;
                const wb = b.workspace?.id ?? 0;
                return wa !== wb ? wa - wb : String(a.title ?? "").localeCompare(String(b.title ?? ""));
            })

            function activeIndex(): int {
                const address = String(Hyprland.activeToplevel?.address ?? "");
                if (address === "")
                    return -1;
                return overlay.windows.findIndex(t => String(t.address ?? "") === address);
            }

            // First tap goes to the window after the active one, like Alt+Tab
            function initialIndex(): int {
                if (overlay.windows.length === 0)
                    return 0;
                const active = overlay.activeIndex();
                return active < 0 ? 0 : (active + 1) % overlay.windows.length;
            }

            function updatePreview(): void {
                // Clear first: swapping the live source in one step could
                // leave the new context without a frame
                shot.captureSource = null;
                previewSwap.restart();
            }

            function move(delta: int): void {
                if (overlay.windows.length === 0)
                    return;
                overlay.selected = (overlay.selected + delta + overlay.windows.length) % overlay.windows.length;
                list.positionViewAtIndex(overlay.selected, ListView.Contain);
            }

            function selector(address): string {
                return "address:0x" + String(address ?? "").replace(/^0x/, "");
            }

            function activate(): void {
                const tl = overlay.windows[overlay.selected];
                if (tl)
                    WindowSwitcherService.focus(overlay.selector(tl.address));
                else
                    WindowSwitcherService.close();
            }

            onVisibleChanged: {
                if (!visible)
                    return;
                selected = initialIndex();
                currentWindow = windows[selected] ?? null;
                updatePreview();
                list.positionViewAtIndex(selected, ListView.Contain);
                keyCatcher.forceActiveFocus();
            }

            onWindowsChanged: {
                if (selected >= windows.length)
                    selected = Math.max(0, windows.length - 1);
                currentWindow = windows[selected] ?? null;
                updatePreview();
            }

            Component.onCompleted: updatePreview()

            Timer {
                id: previewSwap
                interval: 80
                onTriggered: {
                    if (overlay.visible)
                        shot.captureSource = overlay.currentWindow?.wayland ?? null;
                }
            }


            onSelectedChanged: {
                currentWindow = windows[selected] ?? null;
                updatePreview();
            }

            // The live preview crashes if its toplevel closes: close the
            // switcher first when any window goes away
            Connections {
                target: Hyprland

                function onRawEvent(event) {
                    if (event && event.name === "closewindow")
                        WindowSwitcherService.close();
                }
            }

            Connections {
                target: WindowSwitcherService

                function onCycleRequested(delta: int): void {
                    overlay.move(delta);
                }

                function onActivateRequested(): void {
                    overlay.activate();
                }
            }

            Item {
                id: keyCatcher

                anchors.fill: parent
                focus: true

                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Escape) {
                        WindowSwitcherService.close();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        overlay.activate();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Down || event.key === Qt.Key_Right) {
                        overlay.move(event.modifiers & Qt.ShiftModifier ? -1 : 1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Up || event.key === Qt.Key_Left) {
                        overlay.move(-1);
                        event.accepted = true;
                    }
                }
            }

            // Click outside the card closes the switcher
            MouseArea {
                anchors.fill: parent
                onClicked: WindowSwitcherService.close()
            }

            Rectangle {
                id: card

                anchors.centerIn: parent
                width: Math.min(parent.width - Config.spacing * 8, Config.fontSizeNormal * 62)
                height: Math.min(parent.height - Config.spacing * 8, Config.fontSizeNormal * 34)
                radius: Config.radiusLarge
                color: Config.backgroundTransparentColor
                border.width: 1
                border.color: Qt.alpha(Config.textColor, 0.12)

                PanelShadow {
                    radius: card.radius
                }

                // Keep clicks on the card's empty areas from closing it
                MouseArea {
                    anchors.fill: parent
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Config.spacing * 2
                    spacing: Config.spacing * 2

                    ColumnLayout {
                        Layout.preferredWidth: Math.round(card.width * 0.36)
                        Layout.maximumWidth: Math.round(card.width * 0.36)
                        Layout.fillHeight: true
                        spacing: Config.spacing

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Config.spacing

                            Text {
                                Layout.fillWidth: true
                                text: I18n.tr("Windows")
                                font.family: Config.font
                                font.pixelSize: Config.fontSizeLarge
                                font.bold: true
                                color: Config.textColor
                            }

                            Text {
                                text: overlay.windows.length
                                font.family: Config.font
                                font.pixelSize: Config.fontSizeSmall
                                color: Config.subtextColor
                            }
                        }

                        ListView {
                            id: list

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            model: overlay.windows
                            clip: true
                            spacing: Math.round(Config.padding / 2)
                            boundsBehavior: Flickable.StopAtBounds

                            delegate: Rectangle {
                                id: row

                                required property var modelData
                                required property int index

                                readonly property string appId: modelData.wayland?.appId ?? ""
                                readonly property string icon: appId !== "" ? IconService.url(appId, "") : ""

                                width: ListView.view.width
                                height: Math.round(Config.fontSizeNormal * 2.7)
                                radius: Config.radius
                                color: index === overlay.selected ? Config.surface2Color : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Config.padding
                                    anchors.rightMargin: Config.padding
                                    spacing: Config.spacing

                                    Image {
                                        Layout.preferredWidth: Config.fontSizeNormal + 4
                                        Layout.preferredHeight: Layout.preferredWidth
                                        source: row.icon
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: row.modelData.title || row.appId || I18n.tr("Window")
                                        elide: Text.ElideRight
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeSmall
                                        font.bold: index === overlay.selected
                                        color: Config.textColor
                                    }

                                    Text {
                                        text: (row.modelData.workspace?.id ?? 0) > 0 ? row.modelData.workspace.id : ""
                                        font.family: Config.font
                                        font.pixelSize: Math.round(Config.fontSizeSmall * 0.8)
                                        color: Config.subtextColor
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: overlay.selected = row.index
                                    onClicked: {
                                        overlay.selected = row.index;
                                        overlay.activate();
                                    }
                                }
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: I18n.tr("Tab / ↑↓ to choose · Enter to switch · Esc to close")
                            wrapMode: Text.WordWrap
                            font.family: Config.font
                            font.pixelSize: Math.round(Config.fontSizeSmall * 0.85)
                            color: Config.subtextColor
                        }
                    }

                    Rectangle {
                        id: preview

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumWidth: Math.round(card.width * 0.3)
                        radius: Config.radius
                        color: Config.surface1Color
                        clip: true

                        Image {
                            anchors.centerIn: parent
                            width: Config.fontSizeIconLarge * 2
                            height: width
                            source: overlay.currentWindow?.wayland?.appId ? IconService.url(overlay.currentWindow.wayland.appId, "") : ""
                            fillMode: Image.PreserveAspectFit
                            opacity: shot.hasContent ? 0 : 0.5
                            asynchronous: true
                        }

                        ScreencopyView {
                            id: shot

                            anchors.centerIn: parent
                            live: true
                            // Explicit size: constraintSize could stay at the
                            // 0×0 the RowLayout had when the view was created
                            readonly property real ratio: sourceSize.height > 0 ? sourceSize.width / sourceSize.height : 1
                            width: sourceSize.height > 0 ? Math.min(preview.width, preview.height * ratio) : preview.width
                            height: sourceSize.height > 0 ? width / ratio : preview.height
                            opacity: hasContent ? 1 : 0

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Config.animDuration
                                }
                            }
                        }

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: Math.round(Config.fontSizeNormal * 2.6)
                            gradient: Gradient {
                                GradientStop { position: 0; color: "transparent" }
                                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.55) }
                            }
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: Config.padding * 2
                            text: overlay.currentWindow?.title || I18n.tr("Window")
                            elide: Text.ElideRight
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall
                            font.bold: true
                            color: Config.textColor
                        }
                    }
                }
            }
        }
    }
}

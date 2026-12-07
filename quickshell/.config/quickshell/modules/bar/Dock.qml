pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services

// Optional dock: pinned apps first, then running apps. Auto-hides to a thin
// strip at the bottom edge.
Scope {
    id: root


    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: dock

            required property var modelData

            screen: modelData
            visible: Config.dockEnabled && !AmbientService.visible
            anchors {
                bottom: true
                left: true
                right: true
            }
            implicitHeight: 72
            color: "transparent"
            exclusiveZone: -1
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "qs_dock"

            readonly property bool shown: !Config.dockAutoHide || hover.hovered

            // Dock magnification: icons near the pointer grow, the rest stay
            function magnify(item): real {
                if (!Config.dockMagnify || !panelHover.hovered)
                    return 1;
                const center = item.mapToItem(panel, item.width / 2, 0).x;
                const distance = Math.abs(panelHover.point.position.x - center);
                return 1 + 0.3 * Math.max(0, 1 - distance / (item.width * 2.4));
            }

            mask: Region {
                x: 0
                y: dock.shown ? 0 : dock.height - 2
                width: dock.width
                height: dock.shown ? dock.height : 2
            }

            HoverHandler {
                id: hover
            }

            Rectangle {
                id: panel

                anchors.horizontalCenter: parent.horizontalCenter
                y: dock.shown ? 0 : dock.height
                width: Math.min(dock.width - Config.spacing * 2, row.implicitWidth + Config.padding * 4)
                height: dock.height - Config.padding * 2
                radius: Config.radiusLarge
                color: Config.barBackground === "glass" ? Qt.alpha(Config.surface0Color, 0.55) : Config.cardColor
                border.width: Config.barBackground === "glass" ? 1 : 0
                border.color: Config.barGlassBorder

                Behavior on y {
                    NumberAnimation {
                        duration: Config.animDurationLong
                        easing.type: Easing.OutExpo
                    }
                }

                HoverHandler {
                    id: panelHover
                }

                RowLayout {
                    id: row

                    anchors.centerIn: parent
                    spacing: Config.padding

                    Rectangle {
                        id: launcherIcon

                        implicitWidth: Config.fontSizeIconLarge + Config.padding * 2
                        implicitHeight: implicitWidth
                        radius: Config.radiusLarge
                        color: launcherMouse.containsMouse ? Config.surface2Color : "transparent"
                        transformOrigin: Item.Bottom
                        scale: dock.magnify(launcherIcon)

                        Behavior on scale {
                            NumberAnimation {
                                duration: Config.animDurationShort
                                easing.type: Easing.OutCubic
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "󰀻"
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeIcon
                            color: Config.accentColor
                        }

                        MouseArea {
                            id: launcherMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: LauncherService.toggle()
                        }
                    }

                    Repeater {
                        model: root.apps

                        Rectangle {
                            id: iconButton

                            required property var modelData

                            readonly property bool running: modelData.address !== ""

                            implicitWidth: Config.fontSizeIconLarge + Config.padding * 2
                            implicitHeight: implicitWidth
                            radius: Config.radiusLarge
                            color: iconMouse.containsMouse ? Config.surface2Color : "transparent"
                            transformOrigin: Item.Bottom
                            scale: dock.magnify(iconButton)

                            Behavior on scale {
                                NumberAnimation {
                                    duration: Config.animDurationShort
                                    easing.type: Easing.OutCubic
                                }
                            }

                            Image {
                                anchors.centerIn: parent
                                width: Config.fontSizeIconLarge
                                height: width
                                source: iconButton.modelData.icon
                                sourceSize: Qt.size(width * 2, height * 2)
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                            }

                            Rectangle {
                                visible: iconButton.running
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 3
                                width: 4
                                height: 4
                                radius: 2
                                color: Config.accentColor
                            }

                            MouseArea {
                                id: iconMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.activate(iconButton.modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    readonly property var apps: {
        const list = [];
        const seen = {};
        for (const id of LauncherService.favorites) {
            const entry = LauncherService.entryById(id) ?? DesktopEntries.heuristicLookup(id);
            if (!entry)
                continue;
            const key = LauncherService.appId(entry);
            if (seen[key])
                continue;
            seen[key] = true;
            list.push({
                entry: entry,
                icon: IconService.url(entry.icon || key, "application-x-executable"),
                address: _addressFor(key)
            });
        }
        for (const tl of Hyprland.toplevels.values) {
            const appId = tl.wayland?.appId || tl.lastIpcObject?.class || "";
            if (appId === "")
                continue;
            const key = appId.toLowerCase();
            if (seen[key])
                continue;
            const entry = DesktopEntries.heuristicLookup(appId);
            if (!entry)
                continue;
            seen[key] = true;
            list.push({
                entry: entry,
                icon: IconService.url(entry.icon || appId, "application-x-executable"),
                address: String(tl.address ?? "")
            });
        }
        return list;
    }

    function _addressFor(appId: string): string {
        const lower = appId.toLowerCase();
        for (const tl of Hyprland.toplevels.values) {
            const id = (tl.wayland?.appId || tl.lastIpcObject?.class || "").toLowerCase();
            if (id === lower)
                return String(tl.address ?? "");
        }
        return "";
    }

    function activate(item): void {
        if (item.address !== "") {
            const address = "address:0x" + String(item.address).replace(/^0x/, "");
            Hyprland.dispatch('hl.dsp.focus({ window = "' + address + '" })');
            return;
        }
        if (item.entry)
            LauncherService.launch(item.entry);
    }
}

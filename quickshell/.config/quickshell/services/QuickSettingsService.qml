pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config

// Quick Settings state: which screen it is open on, the page it shows and
// the toggle tiles. Each bar has its own QuickSettingsWindow that shows
// itself while `screen` names it
Singleton {
    id: root

    // Screen name it is open on ("" = closed) and the page shown ("" = main)
    property string screen: ""
    property string page: ""

    signal shown

    // Sub-pages, how deep each sits (the slide direction follows it) and
    // the page "back" leads to
    readonly property var pages: ({
            "": {
                depth: 0,
                back: ""
            },
            wifi: {
                depth: 1,
                back: ""
            },
            wifiPassword: {
                depth: 2,
                back: "wifi"
            },
            bluetooth: {
                depth: 1,
                back: ""
            },
            nightLight: {
                depth: 1,
                back: ""
            },
            sound: {
                depth: 1,
                back: ""
            },
            powerProfile: {
                depth: 1,
                back: ""
            },
            remoteDesktop: {
                depth: 1,
                back: ""
            }
        })

    function hasPage(id: string): bool {
        return pages[id] !== undefined;
    }

    function depth(id: string): int {
        return pages[id]?.depth ?? 0;
    }

    function showPage(id: string): void {
        if (hasPage(id))
            page = id;
    }

    function back(): void {
        page = pages[page]?.back ?? "";
    }

    // Opens on `pageId` ("" = the main page)
    function open(pageId: string, screenName: string): void {
        page = hasPage(pageId) ? pageId : "";
        screen = screenName;
        shown();
    }

    function close(): void {
        screen = "";
    }

    // Closes when already open on that screen (and page, when one is
    // given), otherwise opens or switches to it
    function toggle(pageId: string, screenName: string): void {
        if (screen === screenName && (pageId === "" || pageId === page))
            close();
        else
            open(pageId, screenName);
    }

    function focusedScreen(): string {
        return Hyprland.focusedMonitor?.name ?? "";
    }

    // ========================================================================
    // SHORTCUTS
    // ========================================================================

    // Closes the popup, then runs a shortcut (screenshot, clipboard, lock,
    // power menu, settings with `settingsPage`, "" for its first page) once
    // the popup is gone (WindowManagerService.openAfterClose). The page that
    // asked is destroyed with the popup, so this runs from the service
    function runShortcut(action: string, settingsPage: string): void {
        close();
        // The screenshot also waits for the popup's scale animation, so it
        // isn't captured
        WindowManagerService.openAfterClose("", () => root._run(action, settingsPage), action === "screenshot" ? Config.animDurationLong : 0);
    }

    function _run(action: string, settingsPage: string): void {
        switch (action) {
        case "screenshot":
            ShortcutService.screenshotRequested();
            break;
        case "clipboard":
            LauncherService.showMode("clipboard");
            break;
        case "lock":
            IdleService.lock();
            break;
        case "power":
            PowerService.show();
            break;
        case "settings":
            SettingsService.open(settingsPage);
            break;
        }
    }

    // ========================================================================
    // TILES
    // ========================================================================

    // A toggle tile: `toggle` runs on click, `page` (if any) holds its details
    component Tile: QtObject {
        required property string tileId
        property string label
        property string icon
        property string status
        property bool active
        property bool available: true
        property string page: ""
        property var toggle: () => {}
    }

    // Every tile, in the default order
    readonly property list<Tile> allTiles: [
        Tile {
            tileId: "wifi"
            // With a cable it shows the cable (lit; its name, speed and IP
            // are on the page), and a click still switches the Wi-Fi radio
            label: NetworkService.ethernetConnected ? I18n.tr("Network") : I18n.tr("Wi-Fi")
            icon: NetworkService.ethernetConnected ? NetworkService.wiredIcon : NetworkService.systemIcon
            status: NetworkService.ethernetConnected ? I18n.tr("Wired") : NetworkService.statusText
            active: NetworkService.ethernetConnected || NetworkService.wifiEnabled
            page: "wifi"
            toggle: () => NetworkService.toggleWifi()
        },
        Tile {
            tileId: "bluetooth"
            label: I18n.tr("Bluetooth")
            icon: BluetoothService.systemIcon
            status: BluetoothService.statusText
            active: BluetoothService.isPowered
            available: BluetoothService.adapter !== null
            page: "bluetooth"
            toggle: () => BluetoothService.togglePower()
        },
        Tile {
            tileId: "nightLight"
            label: I18n.tr("Night light")
            icon: BrightnessService.nightLightIcon
            status: BrightnessService.nightLightEnabled ? BrightnessService.nightLightTemperature + "K" : I18n.tr("Off")
            active: BrightnessService.nightLightEnabled
            page: "nightLight"
            toggle: () => BrightnessService.toggleNightLight()
        },
        Tile {
            tileId: "dnd"
            label: I18n.tr("Do not disturb")
            // md-bell_off / md-bell
            icon: NotificationService.dndEnabled ? "\u{f009b}" : "\u{f009a}"
            status: NotificationService.dndEnabled ? I18n.tr("On") : I18n.tr("Off")
            active: NotificationService.dndEnabled
            toggle: () => NotificationService.toggleDnd()
        },
        Tile {
            tileId: "caffeine"
            label: I18n.tr("Caffeine")
            // md-coffee / md-coffee_outline
            icon: IdleService.caffeineEnabled ? "\u{f06ca}" : "\u{f0faa}"
            status: IdleService.caffeineEnabled ? I18n.tr("Awake") : I18n.tr("Off")
            active: IdleService.caffeineEnabled
            toggle: () => IdleService.toggleCaffeine()
        },
        Tile {
            tileId: "remoteDesktop"
            label: I18n.tr("Remote desktop")
            icon: "\u{f08b9}"
            status: RemoteDesktopService.busy ? (RemoteDesktopService.active ? I18n.tr("Stopping…") : I18n.tr("Starting…")) : RemoteDesktopService.active ? RemoteDesktopService.host : I18n.tr("Off")
            active: RemoteDesktopService.active || RemoteDesktopService.busy
            page: "remoteDesktop"
            toggle: () => {
                if (RemoteDesktopService.active) {
                    RemoteDesktopService.stop();
                } else {
                    root.showPage("remoteDesktop");
                    RemoteDesktopService.start();
                }
            }
        },
        Tile {
            tileId: "vpnKeepAwake"
            label: I18n.tr("VPN awake")
            // md-lock / md-lock_open
            icon: VpnKeepAwakeService.active ? "\u{f023}" : "\u{f09c}"
            status: VpnKeepAwakeService.active ? I18n.tr("Sleep blocked") : I18n.tr("Off")
            active: VpnKeepAwakeService.active
            toggle: () => VpnKeepAwakeService.toggle()
        },
        Tile {
            tileId: "powerProfile"
            label: I18n.tr("Power profile")
            icon: PowerProfileService.icon(PowerProfileService.profile)
            status: PowerProfileService.label(PowerProfileService.profile)
            // Lit away from the default
            active: PowerProfileService.profile !== "balanced"
            available: PowerProfileService.available && PowerProfileService.showTile
            page: "powerProfile"
            toggle: () => PowerProfileService.cycle()
        },
        Tile {
            tileId: "batteryCare"
            label: I18n.tr("Battery 80%")
            icon: BatteryCareService.enabled ? "󰂀" : "󰂄"
            status: BatteryCareService.stateText
            active: BatteryCareService.enabled
            available: BatteryService.hasBattery && BatteryCareService.available
            toggle: () => BatteryCareService.toggle()
        },
        Tile {
            tileId: "focus"
            label: I18n.tr("Focus timer")
            icon: "󰔛"
            status: FocusService.active ? FocusService.label + " · " + FocusService.formatted : I18n.tr("25 minutes")
            active: FocusService.active
            toggle: () => FocusService.toggle()
        },
        Tile {
            tileId: "replay"
            label: I18n.tr("Instant replay")
            icon: "󰑊"
            status: ReplayService.active ? I18n.tr("%1 s buffer", ReplayService.seconds) : I18n.tr("Off")
            active: ReplayService.active
            toggle: () => ReplayService.toggleBuffer()
        },
        Tile {
            tileId: "recorder"
            label: I18n.tr("Screen recording")
            icon: RecorderService.recording ? "󰻂" : "󰻃"
            status: RecorderService.recording ? RecorderService.formatted : RecorderService.starting ? I18n.tr("Selecting…") : I18n.tr("Ready")
            active: RecorderService.recording
            toggle: () => RecorderService.toggle()
        },
        Tile {
            tileId: "gameMode"
            label: I18n.tr("Game mode")
            icon: "󰊗"
            status: GameModeService.active ? I18n.tr("Performance · DND") : I18n.tr("Off")
            active: GameModeService.active
            toggle: () => GameModeService.toggle()
        },
        Tile {
            tileId: "desktopWidgets"
            label: I18n.tr("Desktop widgets")
            icon: "▦"
            status: DesktopWidgetsService.edit ? I18n.tr("Moving") : I18n.tr("Arrange")
            active: DesktopWidgetsService.edit
            toggle: () => {
                root.close();
                DesktopWidgetsService.edit = !DesktopWidgetsService.edit;
            }
        },
        Tile {
            tileId: "sidebar"
            label: I18n.tr("Sidebar")
            icon: "▤"
            status: SidebarService.open ? I18n.trc("state", "Open") : I18n.trc("state", "Closed")
            active: SidebarService.open
            toggle: () => {
                root.close();
                SidebarService.toggle();
            }
        },
        Tile {
            tileId: "gamebar"
            label: I18n.tr("Game bar")
            icon: "󰍹"
            status: GameBarService.open ? I18n.trc("state", "Open") : I18n.trc("state", "Closed")
            active: GameBarService.open
            available: GameBarService.enabled
            toggle: () => {
                root.close();
                GameBarService.toggle();
            }
        },
        Tile {
            tileId: "dictation"
            label: I18n.tr("Dictation")
            icon: DictationService.recording ? "󰓛" : "󰍬"
            status: !DictationService.enabled ? I18n.tr("Off") : DictationService.recording ? I18n.tr("Recording") : DictationService.status === "transcribing" ? I18n.tr("Transcribing…") : I18n.tr("Ready")
            active: DictationService.enabled && DictationService.recording
            available: DictationService.enabled
            toggle: () => {
                root.close();
                DictationService.toggle();
            }
        },
        Tile {
            tileId: "mic"
            label: I18n.tr("Microphone")
            icon: AudioService.sourceIcon
            status: AudioService.sourceMuted ? I18n.tr("Muted") : I18n.tr("On")
            active: AudioService.sourceReady && !AudioService.sourceMuted
            toggle: () => AudioService.toggleSourceMute()
        }
    ]

    // User order of tile ids, edited by dragging in the panel
    property bool editTiles: false
    readonly property var tileOrder: StateService.get("quickSettings.order", [])
    readonly property var hidden: StateService.get("quickSettings.hidden", [])

    function isHidden(id: string): bool {
        return Array.from(root.hidden).indexOf(id) >= 0;
    }

    function setHidden(id: string, hidden: bool): void {
        const list = Array.from(root.hidden);
        const index = list.indexOf(id);
        if (hidden && index < 0)
            list.push(id);
        else if (!hidden && index >= 0)
            list.splice(index, 1);
        StateService.set("quickSettings.hidden", list);
    }

    function showAllTiles(): void {
        StateService.set("quickSettings.hidden", []);
    }

    // Tiles the panel shows, in order: the saved ids first, then any tile
    // that wasn't in the list (new version, or unavailable when saved)
    readonly property var tiles: {
        const byId = {};
        const hidden = Array.from(root.hidden);
        for (let i = 0; i < allTiles.length; i++)
            byId[allTiles[i].tileId] = allTiles[i];
        const out = [];
        for (const id of tileOrder) {
            const tile = byId[id];
            if (tile && tile.available && hidden.indexOf(id) < 0 && !out.includes(tile))
                out.push(tile);
        }
        for (let i = 0; i < allTiles.length; i++) {
            if (allTiles[i].available && hidden.indexOf(allTiles[i].tileId) < 0 && !out.includes(allTiles[i]))
                out.push(allTiles[i]);
        }
        return out;
    }

    function moveTile(fromId: string, toId: string): void {
        const order = tiles.map(t => t.tileId);
        const from = order.indexOf(fromId);
        const to = order.indexOf(toId);
        if (from < 0 || to < 0 || from === to)
            return;
        order.splice(to, 0, order.splice(from, 1)[0]);
        StateService.set("quickSettings.order", order);
    }

    // ========================================================================
    // IPC — qs ipc call quicksettings <function> [page]
    // ========================================================================

    IpcHandler {
        target: "quicksettings"

        // Pages: wifi, bluetooth, nightLight, sound, powerProfile
        function toggle(page: string): void {
            root.toggle(page, root.focusedScreen());
        }

        function open(page: string): void {
            root.open(page, root.focusedScreen());
        }

        function close(): void {
            root.close();
        }

        function editTiles(): void {
            root.editTiles = !root.editTiles;
        }

        function moveTile(fromId: string, toId: string): void {
            root.moveTile(fromId, toId);
        }

        function hideTile(id: string, hidden: bool): void {
            root.setHidden(id, hidden);
        }

        function showAllTiles(): void {
            root.showAllTiles();
        }

        function state(): string {
            return JSON.stringify({
                hidden: root.hidden,
                tiles: root.tiles.map(t => t.tileId)
            });
        }
    }
}

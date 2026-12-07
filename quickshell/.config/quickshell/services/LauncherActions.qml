pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

// Shell actions for the launcher's ">" mode. Each item is
// { id, name, comment, glyph, keywords, run, confirm? }; `confirm` asks for a
// second Enter. Toggles name the state they switch to
Singleton {
    id: root

    // Destructive ones count down in the power menu (PowerService.request)
    readonly property var power: PowerService.availableActions.map(a => ({
                id: a.id,
                name: a.name,
                comment: a.comment,
                glyph: a.glyph,
                keywords: a.keywords,
                run: () => PowerService.request(a.id)
            })).concat([
            {
                id: "power-menu",
                name: I18n.tr("Power menu"),
                comment: I18n.tr("Lock, suspend, log out, reboot or shut down"),
                glyph: "\u{f0426}",
                keywords: ["session"],
                run: () => PowerService.show()
            }
        ])

    readonly property var tools: [
        {
            id: "screenshot",
            name: I18n.tr("Take a screenshot"),
            comment: I18n.tr("Select a region, a window or the screen"),
            glyph: "\u{f0e51}",
            keywords: ["print", "capture"],
            run: () => ShortcutService.screenshotRequested()
        },
        {
            id: "reminder",
            name: I18n.tr("Add a reminder"),
            comment: I18n.tr("Open the local reminders page"),
            glyph: "󰃰",
            keywords: ["reminder", "calendar", "notification", "alarm"],
            run: () => SettingsService.open("reminders")
        },
        {
            id: "note-save",
            name: I18n.tr("Save clipboard as note"),
            comment: I18n.tr("Keep the selection in the notes mode (\")"),
            glyph: "󰎞",
            keywords: ["note", "clipboard", "memo"],
            run: () => NotesService.addFromClipboard()
        },
        {
            id: "task-add",
            name: I18n.tr("Add a task"),
            comment: I18n.tr("Open the local todo list"),
            glyph: "󰄱",
            keywords: ["task", "todo", "checklist"],
            run: () => SettingsService.open("tasks")
        },
        {
            id: "compress-folder",
            name: I18n.tr("Compress a folder"),
            comment: I18n.tr("Create a .tar.gz in ~/Archives"),
            glyph: "󰐱",
            keywords: ["zip", "tar", "archive", "compress"],
            run: () => ArchiveService.compressFolder()
        },
        {
            id: "extract-archive",
            name: I18n.tr("Extract an archive"),
            comment: I18n.tr("Unpack a .tar.gz or .zip into ~/Archives"),
            glyph: "󰐱",
            keywords: ["unzip", "tar", "archive", "extract"],
            run: () => ArchiveService.extractArchive()
        },
        {
            id: "snippet-save",
            name: I18n.tr("Save clipboard as snippet"),
            comment: I18n.tr("Keep the current selection in the snippets mode (#)"),
            glyph: "󰅍",
            keywords: ["snippet", "clipboard", "template", "save"],
            run: () => SnippetService.addFromClipboard()
        },
        {
            id: "clipboard",
            name: I18n.tr("Clipboard history"),
            comment: I18n.tr("Paste something copied earlier"),
            glyph: "\u{f014d}",
            keywords: ["paste", "copy"],
            // Switches the launcher to its clipboard mode
            stay: true,
            run: () => LauncherService.toggleMode("clipboard")
        },
        {
            id: "session-save",
            name: I18n.tr("Save the current session"),
            comment: I18n.tr("Keep the windows and their workspaces, then restore them later"),
            glyph: "󰆓",
            keywords: ["session", "layout", "workspace", "windows", "save"],
            run: () => SessionLayoutService.save("")
        },
        {
            id: "session-restore",
            name: I18n.tr("Restore the last session"),
            comment: I18n.tr("Move the windows back and launch missing apps"),
            glyph: "󰑮",
            keywords: ["session", "layout", "workspace", "windows", "restore"],
            run: () => SessionLayoutService.restoreLast()
        },
        {
            id: "save-replay",
            name: I18n.tr("Save the last 30 seconds"),
            comment: I18n.tr("Instant replay: write the buffer to a video file"),
            glyph: "󰑊",
            keywords: ["replay", "clip", "instant", "shadowplay", "30 seconds"],
            run: () => ReplayService.saveClip()
        },
        {
            id: "record-screen",
            name: RecorderService.recording ? I18n.tr("Stop the recording") : I18n.tr("Record the screen"),
            comment: RecorderService.recording ? I18n.tr("%1 · %2", RecorderService.formatted, RecorderService.fileName) : I18n.tr("Full screen, system and microphone audio, saved in Vidéos/Enregistrements"),
            glyph: "󰻂",
            keywords: ["record", "capture", "video", "screen"],
            run: () => RecorderService.toggle()
        },
        {
            id: "record-region",
            name: I18n.tr("Record a screen region"),
            comment: I18n.tr("Select an area with the mouse, then record it"),
            glyph: "󰩬",
            keywords: ["record", "region", "area", "video"],
            run: () => RecorderService.startRegion()
        },
        {
            id: "wallpaper",
            name: I18n.tr("Random wallpaper"),
            comment: I18n.tr("Pick another wallpaper from your library"),
            glyph: "\u{f049f}",
            keywords: ["background", "shuffle"],
            run: () => WallpaperService.setRandomWallpaper()
        }
    ]

    readonly property var toggles: [
        {
            id: "dnd",
            name: NotificationService.dndEnabled ? I18n.tr("Turn off Do not disturb") : I18n.tr("Turn on Do not disturb"),
            comment: NotificationService.dndEnabled ? I18n.tr("Notification popups are hidden") : I18n.tr("Hide notification popups"),
            glyph: NotificationService.dndEnabled ? "\u{f009a}" : "\u{f009b}",
            keywords: ["dnd", "notifications", "silence"],
            run: () => NotificationService.toggleDnd()
        },
        {
            id: "caffeine",
            name: IdleService.caffeineEnabled ? I18n.tr("Turn off Caffeine") : I18n.tr("Turn on Caffeine"),
            comment: IdleService.caffeineEnabled ? I18n.tr("The screen is kept awake") : I18n.tr("Keep the screen awake"),
            glyph: IdleService.caffeineEnabled ? "\u{f0faa}" : "\u{f0176}",
            keywords: ["awake", "idle", "inhibit"],
            run: () => IdleService.toggleCaffeine()
        },
        {
            id: "vpn-keepawake",
            name: VpnKeepAwakeService.active ? I18n.tr("Turn off VPN keep-awake") : I18n.tr("Keep awake for VPN"),
            comment: VpnKeepAwakeService.active ? I18n.tr("The lid won't suspend; the VPN stays reachable") : I18n.tr("Block lid suspend while the VPN server is needed"),
            glyph: VpnKeepAwakeService.active ? "\u{f023}" : "\u{f09c}",
            keywords: ["vpn", "xray", "awake", "lid", "veille", "suspend"],
            run: () => VpnKeepAwakeService.toggle()
        },
        {
            id: "remote-desktop",
            name: RemoteDesktopService.active ? I18n.tr("Stop the remote desktop") : I18n.tr("Share this screen in a browser"),
            comment: RemoteDesktopService.active ? I18n.tr("Stop the token link and the wayvnc session") : I18n.tr("Start a LAN remote desktop, then open Quick Settings for the link"),
            glyph: "\u{f08b9}",
            keywords: ["remote", "desktop", "vnc", "novnc", "screen", "bureau", "distant", "partage"],
            run: () => {
                if (RemoteDesktopService.active) {
                    RemoteDesktopService.stop();
                } else {
                    RemoteDesktopService.start();
                    QuickSettingsService.open("remoteDesktop", QuickSettingsService.focusedScreen());
                }
            }
        },
        {
            id: "replay-toggle",
            name: ReplayService.active ? I18n.tr("Turn off instant replay") : I18n.tr("Turn on instant replay"),
            comment: ReplayService.active ? I18n.tr("The 30-second buffer is using RAM") : I18n.tr("Keep the last 30 seconds ready to save"),
            glyph: "󰑊",
            keywords: ["replay", "buffer", "instant", "shadowplay"],
            run: () => ReplayService.toggleBuffer()
        },
        {
            id: "game-mode",
            name: GameModeService.active ? I18n.tr("Turn off game mode") : I18n.tr("Turn on game mode"),
            comment: I18n.tr("Performance profile, DND, no blur or animations"),
            glyph: "󰊗",
            keywords: ["game", "performance", "gaming", "focus"],
            run: () => GameModeService.toggle()
        },
        {
            id: "focus",
            name: FocusService.active ? I18n.tr("Stop the focus timer") : I18n.tr("Start a focus timer"),
            comment: FocusService.active ? I18n.tr("%1 · %2 left", FocusService.label, FocusService.formatted) : I18n.tr("25 minutes without notifications, then a 5 minute break"),
            glyph: "󰔛",
            keywords: ["pomodoro", "focus", "timer", "concentration", "study"],
            run: () => FocusService.toggle()
        },
        {
            id: "night-light",
            name: BrightnessService.nightLightEnabled ? I18n.tr("Turn off Night light") : I18n.tr("Turn on Night light"),
            comment: BrightnessService.nightLightEnabled ? I18n.tr("The screen is warmer") : I18n.tr("Warmer colors for the evening"),
            glyph: "\u{f0594}",
            keywords: [I18n.tr("blue light"), "warm"],
            run: () => BrightnessService.toggleNightLight()
        }
    ]

    // One action per Settings page
    readonly property var settings: SettingsService.pages.map(page => ({
                id: "settings-" + page.id,
                name: I18n.tr("%1 settings", I18n.translate(page.label)),
                comment: I18n.translate(page.description),
                glyph: page.icon,
                keywords: ["settings", "preferences", page.category, page.label, I18n.translate(page.category)],
                run: () => SettingsService.open(page.id)
            }))

    readonly property var items: [...toggles, ...tools, ...settings, ...power]
}

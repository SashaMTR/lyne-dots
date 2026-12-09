pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import "fuzzy.js" as Fuzzy

Singleton {
    id: root

    // ========================================================================
    // PROPERTIES
    // ========================================================================

    property bool visible: false
    // Monitor the launcher opened on (the focused one), so only that bar's
    // button lights up and animates; "" when Hyprland doesn't say
    property string screenName: ""
    property string query: ""
    // Index into `entries` (favorites first, then the results)
    property int selectedIndex: 0

    // Most used apps first; off keeps the list alphabetical
    readonly property bool rankByUsage: StateService.get("launcher.rankByUsage", true)

    // Persisted app ids. Usage is a list of { id, count, last } (not a map:
    // lyne's state sync keeps lists whole but drops keys missing from defaults)
    readonly property var favorites: StateService.get("launcher.favorites", [])
    readonly property var hidden: StateService.get("launcher.hidden", [])
    readonly property var usage: StateService.get("launcher.usage", [])

    // Layout template: "spotlight" (default), "sidebar", "dropdown" or "grid"
    readonly property string style: StateService.get("launcher.style", "spotlight")
    // Where the template sits, when it has a choice: spotlight "center",
    // "top" or "bottom" (against that screen edge, or the bar when it's
    // there), sidebar "left" or "right". Falls back to the template's first
    // option when the saved one belongs to another template
    readonly property var positions: ({
            spotlight: ["center", "top", "bottom"],
            sidebar: ["left", "right"]
        })
    readonly property string position: positionFor(style)
    // Search field "top", "bottom", or "auto": by the bottom edge when the
    // panel hangs from it, so it stays put and the list grows away from it
    readonly property string order: StateService.get("launcher.order", "top")

    // Usage keeps at most this many apps, the least recently used go first
    readonly property int usageLimit: 200

    // Incremented on each open to force re-evaluation of the app list
    property int _refreshToken: 0

    // ========================================================================
    // MODES
    // ========================================================================

    // Picked by the first char of the query; Ctrl+Tab cycles through them
    readonly property var modes: [
        {
            id: "apps",
            prefix: "",
            label: I18n.tr("Apps"),
            icon: "\u{f0349}",
            placeholder: I18n.tr("Search apps…  (> actions, = calculator)")
        },
        {
            id: "windows",
            prefix: "@",
            label: I18n.tr("Windows"),
            icon: "󰖯",
            placeholder: I18n.tr("Search open windows…")
        },
        {
            id: "files",
            prefix: "/",
            label: I18n.tr("Files"),
            icon: "󰈙",
            placeholder: I18n.tr("Search files in your home…")
        },
        {
            id: "tools",
            prefix: "!",
            label: I18n.tr("Tools"),
            icon: "󰒓",
            placeholder: I18n.tr("Password, QR code, emoji…")
        },
        {
            id: "notes",
            prefix: "\"",
            label: I18n.tr("Notes"),
            icon: "󰎞",
            placeholder: I18n.tr("Search notes…")
        },
        {
            id: "recent",
            prefix: "~",
            label: I18n.tr("Recent"),
            icon: "󰋚",
            placeholder: I18n.tr("Search recent files…")
        },
        {
            id: "snippets",
            prefix: "#",
            label: I18n.tr("Snippets"),
            icon: "󰅍",
            placeholder: I18n.tr("Search snippets…  (> actions saves the clipboard)")
        },
        {
            id: "actions",
            prefix: ">",
            label: I18n.tr("Actions"),
            icon: "\u{f140b}",
            placeholder: I18n.tr("Run an action…")
        },
        {
            id: "calc",
            prefix: "=",
            label: I18n.tr("Calculator"),
            icon: "\u{f00ec}",
            placeholder: I18n.tr("Calculate…  (2^10, 5 km to mi, 20% of 150)")
        },
        {
            id: "clipboard",
            prefix: ";",
            label: I18n.tr("Clipboard"),
            icon: "\u{f014d}",
            placeholder: I18n.tr("Search the clipboard…")
        },
        {
            id: "packages",
            prefix: "%",
            label: I18n.tr("Packages"),
            icon: "󰏗",
            placeholder: I18n.tr("Search Arch packages…  (Enter installs with pacman)")
        },
        {
            id: "radio",
            prefix: "&",
            label: I18n.tr("Radio"),
            icon: "󰓃",
            placeholder: I18n.tr("Internet radio stations…")
        }
    ]
    readonly property var mode: modes.find(m => m.prefix !== "" && query.startsWith(m.prefix)) ?? modes[0]
    // Changes only when the mode does (`mode` re-evaluates on every key)
    readonly property string modeId: mode.id
    // The query without the mode prefix
    readonly property string term: query.slice(mode.prefix.length).trim()

    // Id of a `confirm` action waiting for a second Enter
    property string pendingConfirm: ""

    // ========================================================================
    // APPS
    // ========================================================================

    // The indexes below only exist while the launcher is in use (open, and
    // a moment after closing for its exit animation): built, they are the
    // shell's largest service (~35 MB) and followed every app and state
    // change with the launcher closed
    // A shortcut opening something else closes this first
    Connections {
        target: WindowManagerService

        function onCloseRequested(except: string): void {
            if (except !== "Launcher")
                root.hide();
        }
    }

    property bool indexed: false
    onVisibleChanged: {
        if (visible) {
            releaseTimer.stop();
            indexed = true;
        } else {
            releaseTimer.restart();
        }
    }
    Timer {
        id: releaseTimer
        interval: 2000
        onTriggered: root.indexed = false
    }

    // Every visible app, deduplicated
    readonly property var apps: {
        if (!root.indexed)
            return [];
        void root._refreshToken;
        const hiddenIds = new Set(root.hidden);
        const seen = new Set();
        return DesktopEntries.applications.values.filter(app => {
            const id = appId(app);
            if (seen.has(id) || hiddenIds.has(id))
                return false;
            seen.add(id);
            return true;
        });
    }

    // Frecency per app id: launches, halved every two weeks since the last one
    readonly property var scores: {
        const now = Date.now();
        const result = {};
        for (const u of root.usage) {
            const days = (now - u.last) / 86400000;
            result[u.id] = u.count * Math.pow(0.5, days / 14);
        }
        return result;
    }

    // Pinned apps, shown as tiles above the list while nothing is typed
    readonly property var favoriteApps: {
        if (mode.id !== "apps" || term !== "")
            return [];
        const byId = {};
        for (const app of apps)
            byId[appId(app)] = app;
        return favorites.map(id => byId[id]).filter(app => app !== undefined);
    }

    // Prepared search fields per app (see fuzzy.js). Only the name and the
    // command allow scattered letters; the rest must contain the term
    readonly property var appIndex: apps.map(app => ({
                item: app,
                id: appId(app),
                fields: [
                    _field(app.name, 1, true),
                    _field(_commandName(app), 0.7, true),
                    _field(app.genericName, 0.6, false),
                    _field(app.comment, 0.35, false),
                    ...(app.keywords || []).map(k => _field(k, 0.6, false))
                ]
            }))

    readonly property var appMatches: {
        if (mode.id !== "apps")
            return [];
        const pinned = new Set(favorites);
        // Usage and pins break ties within a tier
        return _search(appIndex, id => (rankByUsage ? 15 * Math.log2(1 + (scores[id] ?? 0)) : 0) + (pinned.has(id) ? 25 : 0));
    }

    // Apps below the favorites: most used first, then alphabetical. While
    // searching, the best matches first
    readonly property var filteredApps: {
        if (term !== "")
            return appMatches.map(m => m.item);

        const byName = (a, b) => (a.name || "").localeCompare(b.name || "");
        const byRank = (a, b) => (rankByUsage ? (scores[appId(b)] ?? 0) - (scores[appId(a)] ?? 0) : 0) || byName(a, b);
        const pinned = new Set(favorites);
        return apps.filter(app => !pinned.has(appId(app))).sort(byRank);
    }

    // ========================================================================
    // ACTIONS
    // ========================================================================

    readonly property var actionIndex: LauncherActions.items.map(action => ({
                item: action,
                id: action.id,
                fields: [
                    _field(action.name, 1, true),
                    _field(action.comment, 0.35, false),
                    ...action.keywords.map(k => _field(k, 0.6, false))
                ]
            }))

    readonly property var actionMatches: mode.id === "actions" ? _search(actionIndex, () => 0) : []

    readonly property var filteredActions: term !== "" ? actionMatches.map(m => m.item) : LauncherActions.items

    // ========================================================================
    // CALCULATOR
    // ========================================================================

    property string calcResult: ""
    property string calcError: ""
    // The expression calcResult belongs to
    property string calcExpression: ""

    readonly property var calcItems: {
        if (mode.id !== "calc" || term === "" || calcResult === "")
            return [];
        return [
            {
                id: "calc-result",
                name: calcResult,
                comment: I18n.tr("%1  ·  Enter copies the result", calcExpression),
                glyph: "\u{f018f}",
                run: () => Quickshell.execDetached(["wl-copy", root.calcResult])
            }
        ];
    }

    // ========================================================================
    // CLIPBOARD
    // ========================================================================

    // History entries as launcher items: the preview as the name, a line of
    // details as the comment; `clip` is the ClipboardService entry
    readonly property var clipItems: indexed ? ClipboardService.entries.map(entry => _clipItem(entry)) : []

    // Kinds of entry the clipboard mode shows: "all", "text" (text, paths,
    // colors), "image" or "link". Back to "all" on each open
    property string clipFilter: "all"
    readonly property var clipFilters: [
        {
            id: "all",
            label: I18n.tr("All"),
            icon: "\u{f014d}"
        },
        {
            id: "text",
            label: I18n.tr("Text"),
            icon: "\u{f09a8}"
        },
        {
            id: "image",
            label: I18n.tr("Images"),
            icon: "\u{f0976}"
        },
        {
            id: "link",
            label: I18n.tr("Links"),
            icon: "\u{f0337}"
        }
    ]

    readonly property var shownClips: clipFilter === "all" ? clipItems : clipItems.filter(item => {
        const kind = item.clip.kind;
        return clipFilter === "text" ? kind !== "image" && kind !== "link" : kind === clipFilter;
    })

    readonly property var clipIndex: shownClips.map(item => ({
                item: item,
                id: item.id,
                fields: [_field(item.name, 1, false)]
            }))

    readonly property var clipMatches: mode.id === "clipboard" ? _search(clipIndex, () => 0) : []

    readonly property var filteredClips: term !== "" ? clipMatches.map(m => m.item) : shownClips

    // Glyph per entry kind
    readonly property var clipGlyphs: ({
            text: "\u{f09a8}",
            link: "\u{f0337}",
            color: "\u{f03d8}",
            path: "\u{f024b}",
            image: "\u{f021f}"
        })

    // ========================================================================
    // NOTES
    // ========================================================================

    readonly property var noteItems: indexed ? NotesService.notes.map(note => ({
                id: "note-" + note.id,
                name: note.text.length > 70 ? note.text.slice(0, 70) + "…" : note.text,
                comment: Qt.formatDateTime(new Date(note.created), "yyyy-MM-dd HH:mm"),
                glyph: "󰎞",
                note: note,
                run: () => NotesService.copy(note)
            })) : []

    readonly property var noteIndex: noteItems.map(item => ({
                item: item,
                id: item.id,
                fields: [_field(item.name, 1, true)]
            }))

    readonly property var noteMatches: mode.id === "notes" ? (term === "" ? noteItems.map(item => ({
                item: item,
                id: item.id,
                positions: []
            })) : _search(noteIndex, () => 0)) : []

    // ========================================================================
    // TOOLS
    // ========================================================================

    readonly property var toolItems: [
        {
            id: "tool-password",
            name: I18n.tr("Generate a password"),
            comment: I18n.tr("Copy a random 32-character password"),
            glyph: "󰈯",
            run: () => ToolsService.generatePassword()
        },
        {
            id: "tool-qr",
            name: I18n.tr("QR code from the clipboard"),
            comment: I18n.tr("Create a QR image and open it"),
            glyph: "󰐲",
            run: () => ToolsService.qrFromClipboard()
        },
        ...ToolsService.emojis.map(emoji => ({
            id: "emoji-" + emoji.name,
            name: emoji.name,
            comment: I18n.tr("Copy this emoji"),
            glyph: emoji.glyph,
            run: () => ToolsService.copyEmoji(emoji)
        }))
    ]

    readonly property var toolIndex: toolItems.map(item => ({
                item: item,
                id: item.id,
                fields: [_field(item.name, 1, true), _field(item.comment, 0.35, false)]
            }))

    readonly property var toolMatches: mode.id === "tools" ? (term === "" ? toolItems.map(item => ({
                item: item,
                id: item.id,
                positions: []
            })) : _search(toolIndex, () => 0)) : []

    // ========================================================================
    // RADIO
    // ========================================================================

    function playRadio(name, url) {
        Quickshell.execDetached(["sh", "-c", "p=$(cat /tmp/lyne-radio.pid 2>/dev/null); [ -n \"$p\" ] && kill \"$p\" 2>/dev/null; mpv --no-video --force-window=no --audio-client-name=LyneRadio --title=\"$1\" \"$2\" >/dev/null 2>&1 & echo $! > /tmp/lyne-radio.pid", "sh", name, url]);
    }

    function stopRadio() {
        Quickshell.execDetached(["sh", "-c", "p=$(cat /tmp/lyne-radio.pid 2>/dev/null); [ -n \"$p\" ] && kill \"$p\" 2>/dev/null; rm -f /tmp/lyne-radio.pid"]);
    }

    readonly property var radioItems: [
        {
            id: "radio-stop",
            name: I18n.tr("Stop the radio"),
            comment: I18n.tr("Stops the station started from here"),
            glyph: "󰓛",
            run: () => root.stopRadio()
        },
        {
            id: "radio-fip",
            name: "FIP",
            comment: I18n.tr("Radio France · jazz and eclectic"),
            glyph: "󰓃",
            run: () => root.playRadio("FIP", "https://icecast.radiofrance.fr/fip-hifi.aac")
        },
        {
            id: "radio-france-inter",
            name: "France Inter",
            comment: I18n.tr("Radio France · news and talk"),
            glyph: "󰓃",
            run: () => root.playRadio("France Inter", "https://icecast.radiofrance.fr/franceinter-hifi.aac")
        },
        {
            id: "radio-france-musique",
            name: "France Musique",
            comment: I18n.tr("Radio France · classical"),
            glyph: "󰓃",
            run: () => root.playRadio("France Musique", "https://icecast.radiofrance.fr/francemusique-hifi.aac")
        },
        {
            id: "radio-groove-salad",
            name: "SomaFM Groove Salad",
            comment: I18n.tr("SomaFM · ambient and downtempo"),
            glyph: "󰓃",
            run: () => root.playRadio("Groove Salad", "https://ice1.somafm.com/groovesalad-256-mp3")
        },
        {
            id: "radio-drone-zone",
            name: "SomaFM Drone Zone",
            comment: I18n.tr("SomaFM · atmospheric ambient"),
            glyph: "󰓃",
            run: () => root.playRadio("Drone Zone", "https://ice1.somafm.com/dronezone-256-mp3")
        },
        {
            id: "radio-deep-space-one",
            name: "SomaFM Deep Space One",
            comment: I18n.tr("SomaFM · deep ambient and space music"),
            glyph: "󰓃",
            run: () => root.playRadio("Deep Space One", "https://ice1.somafm.com/deepspaceone-128-mp3")
        },
        {
            id: "radio-paradise",
            name: "Radio Paradise",
            comment: I18n.tr("Eclectic listener-supported radio"),
            glyph: "󰓃",
            run: () => root.playRadio("Radio Paradise", "https://stream.radioparadise.com/aac-320")
        },
        {
            id: "radio-jazz24",
            name: "Jazz24",
            comment: I18n.tr("Jazz, all day"),
            glyph: "󰓃",
            run: () => root.playRadio("Jazz24", "https://live.wostreaming.net/direct/ppm-jazz24aac-ibc1")
        },
        {
            id: "radio-nightride",
            name: "Nightride FM",
            comment: I18n.tr("Synthwave and dark electronic"),
            glyph: "󰓃",
            run: () => root.playRadio("Nightride FM", "https://stream.nightride.fm/nightride.m4a")
        }
    ]

    readonly property var radioIndex: radioItems.map(item => ({
                item: item,
                id: item.id,
                fields: [_field(item.name, 1, true), _field(item.comment, 0.4, false)]
            }))

    readonly property var radioMatches: mode.id === "radio" ? (term === "" ? radioItems.map(item => ({
                item: item,
                id: item.id,
                positions: []
            })) : _search(radioIndex, () => 0)) : []

    // ========================================================================
    // PACKAGES
    // ========================================================================

    property var packageItems: []
    property bool packageLoading: false
    property string packageError: ""
    property string packageTerm: ""

    function searchPackages(text: string): void {
        packageTerm = text;
        if (text === "") {
            packageItems = [];
            packageError = "";
            packageLoading = false;
            return;
        }
        packageLoading = true;
        packageError = "";
        packageProc.command = ["sh", "-c", "command -v pacman >/dev/null || exit 127; pacman -Ss --color=never -- \"$1\" | head -n 240", "sh", text];
        packageProc.running = true;
    }

    // ========================================================================
    // RECENT FILES
    // ========================================================================

    property var recentItems: []
    property bool recentLoading: false
    property string recentError: ""

    readonly property string recentScript: Qt.resolvedUrl("../scripts/recent-files.sh").toString().replace("file://", "")

    function loadRecent(): void {
        if (recentProc.running)
            return;
        recentLoading = true;
        recentError = "";
        recentProc.running = true;
    }

    readonly property var recentIndex: recentItems.map(item => ({
                item: item,
                id: item.id,
                fields: [_field(item.name, 1, true), _field(item.comment, 0.5, false)]
            }))

    readonly property var recentMatches: mode.id === "recent" ? (term === "" ? recentItems.map(item => ({
                item: item,
                id: item.id,
                positions: []
            })) : _search(recentIndex, () => 0)) : []

    // ========================================================================
    // WINDOWS
    // ========================================================================

    // Live list of Hyprland toplevels, read only while the launcher is in
    // use. Focusing goes through hyprctl so it also works from the surface's
    // own process, not just Hyprland's IPC objects.
    readonly property var windowItems: {
        if (!indexed)
            return [];
        void root._refreshToken;
        const list = [];
        for (const tl of Hyprland.toplevels.values) {
            const address = String(tl.address ?? "");
            if (address === "")
                continue;
            const appId = tl.wayland?.appId || tl.lastIpcObject?.class || "";
            const title = tl.title || tl.lastIpcObject?.title || appId;
            const ws = tl.workspace?.id ?? 0;
            list.push({
                id: "window-" + address,
                name: title,
                comment: [appId, ws > 0 ? I18n.tr("Workspace %1", ws) : ""].filter(s => s !== "").join(" · "),
                glyph: "󰖯",
                windowAddress: address,
                run: () => Hyprland.dispatch('hl.dsp.focus({ window = "address:0x' + address.replace(/^0x/, "") + '" })')
            });
        }
        return list.sort((a, b) => a.comment.localeCompare(b.comment) || a.name.localeCompare(b.name));
    }

    readonly property var windowIndex: windowItems.map(item => ({
                item: item,
                id: item.id,
                fields: [_field(item.name, 1, true), _field(item.comment, 0.45, false)]
            }))

    readonly property var windowMatches: mode.id === "windows" ? (term === "" ? windowItems.map(item => ({
                item: item,
                id: item.id,
                positions: []
            })) : _search(windowIndex, () => 0)) : []

    // ========================================================================
    // FILES
    // ========================================================================

    // fd is run only when something is typed; results are plain launcher
    // items, so Enter opens the file with the default app.
    property var fileItems: []
    property bool filesLoading: false
    property string filesTerm: ""
    property string filesError: ""

    readonly property string home: Quickshell.env("HOME")

    function searchFiles(text: string): void {
        filesTerm = text;
        if (text === "") {
            fileItems = [];
            filesError = "";
            filesLoading = false;
            return;
        }
        filesLoading = true;
        filesError = "";
        fileProc.command = ["fd", "--type", "f", "--hidden", "--exclude", ".git", "--exclude", ".cache", "--exclude", "node_modules", "--exclude", ".local/share/Trash", "--exclude", "target", "--max-results", "50", "--absolute-path", "--", text, home];
        fileProc.running = true;
    }

    // ========================================================================
    // SNIPPETS
    // ========================================================================

    readonly property var snippetItems: indexed ? SnippetService.snippets.map(snippet => ({
                id: "snippet-" + snippet.id,
                name: snippet.name,
                comment: snippet.text.length > 90 ? snippet.text.slice(0, 90) + "…" : snippet.text,
                glyph: "󰅍",
                snippet: snippet,
                run: () => SnippetService.copy(snippet)
            })) : []

    readonly property var snippetIndex: snippetItems.map(item => ({
                item: item,
                id: item.id,
                fields: [_field(item.name, 1, true), _field(item.comment, 0.5, false)]
            }))

    readonly property var snippetMatches: mode.id === "snippets" ? (term === "" ? snippetItems.map(item => ({
                item: item,
                id: item.id,
                positions: []
            })) : _search(snippetIndex, () => 0)) : []

    // ========================================================================
    // RESULTS
    // ========================================================================

    // The list for the current mode
    readonly property var results: {
        switch (mode.id) {
        case "actions":
            return filteredActions;
        case "calc":
            return calcItems;
        case "clipboard":
            return filteredClips;
        case "snippets":
            return snippetMatches.map(m => m.item);
        case "recent":
            return recentMatches.map(m => m.item);
        case "tools":
            return toolMatches.map(m => m.item);
        case "notes":
            return noteMatches.map(m => m.item);
        case "windows":
            return windowMatches.map(m => m.item);
        case "files":
            return fileItems;
        case "packages":
            return packageItems;
        case "radio":
            return radioMatches.map(m => m.item);
        default:
            return filteredApps;
        }
    }

    readonly property int favoriteCount: favoriteApps.length
    // Everything that can be selected, in keyboard order
    readonly property var entries: [...favoriteApps, ...results]

    // Matched name chars per item id, for highlighting
    readonly property var namePositions: {
        const map = {};
        for (const m of [...appMatches, ...actionMatches, ...clipMatches, ...windowMatches, ...snippetMatches, ...recentMatches, ...toolMatches, ...noteMatches, ...radioMatches])
            map[m.id] = m.positions;
        return map;
    }

    // ========================================================================
    // PUBLIC FUNCTIONS
    // ========================================================================

    // Saved position if the template offers it, else its first option
    function positionFor(template: string): string {
        const options = positions[template] ?? [];
        let saved = StateService.get("launcher.position", "bottom");
        // Spotlight "bar" (next to the bar) became the bar's edge
        if (saved === "bar")
            saved = Config.barOnBottom ? "bottom" : "top";
        return options.includes(saved) ? saved : options[0] ?? "";
    }

    // Whether the template in that position hangs from the bottom edge:
    // dropdown and sidebar follow the bar, spotlight its own position
    function atBottomEdge(template: string, position: string): bool {
        if (template === "spotlight")
            return position === "bottom";
        return (template === "dropdown" || template === "sidebar") && Config.barOnBottom;
    }

    // Upside-down panel: search at the bottom, the list growing upward
    function isReversed(template: string, position: string): bool {
        return order === "bottom" || (order === "auto" && atBottomEdge(template, position));
    }

    // Apps have no `run`; actions and calculator results do
    function isApp(item): bool {
        return item?.run === undefined;
    }

    function appId(app): string {
        return app?.id || app?.execString || app?.name || "";
    }

    // Name as styled text with the chars matched by the search in accent
    function highlightedName(item, color): string {
        const name = item?.name ?? "";
        const positions = new Set(namePositions[appId(item)] ?? []);
        const escape = c => c === "&" ? "&amp;" : c === "<" ? "&lt;" : c === ">" ? "&gt;" : c;
        let out = "";
        for (let i = 0; i < name.length; i++)
            out += positions.has(i) ? "<b><font color=\"" + color + "\">" + escape(name[i]) + "</font></b>" : escape(name[i]);
        return out;
    }

    function setClipFilter(id: string) {
        clipFilter = id;
        selectedIndex = 0;
    }

    // Deletes a clipboard entry from the history
    function removeClip(item) {
        ClipboardService.remove(item?.clip);
        _clampSelection();
    }

    function openClipLink(item) {
        const text = item?.clip?.text ?? "";
        Qt.openUrlExternally(/^www\./i.test(text) ? "https://" + text : text);
        hide();
    }

    // Switches to the next (or previous) mode, keeping what was typed
    function cycleMode(step: int) {
        const index = modes.indexOf(mode);
        const next = modes[(index + step + modes.length) % modes.length];
        query = next.prefix + query.slice(mode.prefix.length);
    }

    function show() {
        showMode("apps");
    }

    // Opens in a mode, e.g. "clipboard" (SUPER+V)
    function showMode(id: string) {
        _refreshToken++;
        query = modes.find(m => m.id === id)?.prefix ?? "";
        selectedIndex = 0;
        clipFilter = "all";
        screenName = Hyprland.focusedMonitor?.name ?? "";
        visible = true;
        if (id === "clipboard")
            ClipboardService.refresh();
        if (id === "recent")
            loadRecent();
    }

    // Closes if open in that mode, else opens (or switches) to it
    function toggleMode(id: string) {
        if (visible && modeId === id)
            hide();
        else if (visible)
            query = modes.find(m => m.id === id)?.prefix ?? "";
        else
            showMode(id);
    }

    // Opens in a mode with a query already typed (IPC and tests)
    function showQuery(id: string, text: string): void {
        const entry = modes.find(m => m.id === id) ?? modes[0];
        showMode(entry.id);
        query = entry.prefix + text;
    }

    function hide() {
        visible = false;
        query = "";
        selectedIndex = 0;
    }

    function toggle() {
        if (visible)
            hide();
        else
            show();
    }

    // Opens an app, or runs an action / calculator result / clipboard
    // entry. Actions marked `confirm` need a second call while selected;
    // `stay` ones run right away and keep the launcher open
    function activate(item) {
        if (!item)
            return;
        if (isApp(item)) {
            launch(item);
            return;
        }
        if (item.stay) {
            item.run();
            return;
        }
        if (item.confirm && pendingConfirm !== item.id) {
            pendingConfirm = item.id;
            return;
        }
        console.log("[Launcher] Running:", item.id);
        _pendingRun = item.run;
        hide();
        runDelay.restart();
    }

    function activateSelected() {
        activate(entries[selectedIndex]);
    }

    function launch(entry) {
        if (!entry)
            return;

        console.log("[Launcher] Launching:", entry.name);
        _recordUsage(appId(entry));

        // Remove field codes from .desktop (%u, %U, %f, %F, %i, %c, %k, etc)
        let cmd = entry.execString;
        cmd = cmd.replace(/%[uUfFdDnNickvm]/g, "").trim();
        cmd = cmd.replace(/\s+/g, " "); // Remove extra spaces

        // Start in the entry's Path= (or home) instead of the shell's cwd.
        // execDetached here only takes an argv, so the cd goes in the script
        const dir = entry.workingDirectory || Quickshell.env("HOME");
        const script = CursorService.shellEnv + "cd '" + dir.replace(/'/g, "'\\''") + "' 2>/dev/null; " + cmd;
        // Terminal=true entries open in the default terminal (Settings › System › Apps)
        const command = entry.runInTerminal ? AppsService.terminalArgv(["sh", "-c", script]) : ["sh", "-c", script];
        Quickshell.execDetached(command);
        hide();
    }

    // --- Favorites and hidden apps ---

    function isFavorite(app): bool {
        return favorites.includes(appId(app));
    }

    function toggleFavorite(app) {
        const id = appId(app);
        const list = favorites.includes(id) ? favorites.filter(f => f !== id) : [...favorites, id];
        StateService.set("launcher.favorites", list);
        _clampSelection();
    }

    function hideApp(app) {
        const id = appId(app);
        if (hidden.includes(id))
            return;
        StateService.set("launcher.hidden", [...hidden, id]);
        if (favorites.includes(id))
            StateService.set("launcher.favorites", favorites.filter(f => f !== id));
        _clampSelection();
    }

    function unhideApp(id: string) {
        StateService.set("launcher.hidden", hidden.filter(h => h !== id));
    }

    // Moves a favorite `delta` places in the tiles' order
    function moveFavorite(id: string, delta: int) {
        const from = favorites.indexOf(id);
        const to = from + delta;
        if (from === -1 || to < 0 || to >= favorites.length)
            return;
        const list = [...favorites];
        list.splice(from, 1);
        list.splice(to, 0, id);
        StateService.set("launcher.favorites", list);
    }

    function unpin(id: string) {
        StateService.set("launcher.favorites", favorites.filter(f => f !== id));
    }

    function clearUsage() {
        StateService.set("launcher.usage", []);
    }

    // Desktop entry for an id, hidden or not (null once uninstalled)
    function entryById(id: string): var {
        return DesktopEntries.applications.values.find(app => appId(app) === id) ?? null;
    }

    // ========================================================================
    // NAVIGATION
    // ========================================================================

    // Moves the selection by `delta` entries, clamped to the list
    function move(delta: int) {
        select(selectedIndex + delta);
    }

    function select(index: int) {
        selectedIndex = Math.max(0, Math.min(entries.length - 1, index));
    }

    function selectFirst() {
        selectedIndex = 0;
    }

    function selectLast() {
        select(entries.length - 1);
    }

    function _clampSelection() {
        select(selectedIndex);
    }

    // ========================================================================
    // INTERNALS
    // ========================================================================

    function _field(text, weight: real, fuzzy: bool): var {
        return {
            target: Fuzzy.prepare(text || ""),
            weight: weight,
            fuzzy: fuzzy
        };
    }

    // Fuzzy search over an index of { item, id, fields } (the first field is
    // the name). Every term must match some field and the best one counts.
    // Returns [{ item, id, score, positions }] best first, where positions
    // are the matched chars of the name
    function _search(index, bonus): var {
        const terms = Fuzzy.normalize(term).text.split(/\s+/).filter(t => t !== "");
        if (terms.length === 0)
            return [];

        const results = [];
        for (const entry of index) {
            let total = 0;
            let positions = [];
            let matched = true;

            for (const t of terms) {
                let best = null;
                entry.fields.forEach((field, i) => {
                    const result = Fuzzy.score(t, field.target, field.fuzzy);
                    if (result && (!best || result.score * field.weight > best.value))
                        best = {
                            value: result.score * field.weight,
                            fromName: i === 0,
                            positions: result.positions
                        };
                });
                if (!best) {
                    matched = false;
                    break;
                }
                total += best.value;
                if (best.fromName)
                    positions = positions.concat(best.positions);
            }
            if (!matched)
                continue;

            results.push({
                item: entry.item,
                id: entry.id,
                score: total + bonus(entry.id),
                positions: positions
            });
        }

        return results.sort((a, b) => b.score - a.score || (a.item.name || "").localeCompare(b.item.name || ""));
    }

    // Executable name, or the last part of the id, so "code" finds VS Code
    function _commandName(app): string {
        const words = (app.execString || "").split(/\s+/).filter(w => w !== "env" && !w.includes("="));
        const exec = (words[0] || "").split("/").pop();
        const idTail = (app.id || "").split(".").pop();
        return exec === idTail ? exec : exec + " " + idTail;
    }

    function _clipItem(entry): var {
        const image = entry.kind === "image";
        const size = entry.width > 0 ? entry.width + "×" + entry.height + "  ·  " : "";
        return {
            id: "clip-" + entry.id,
            name: image ? I18n.tr("Image") : entry.text,
            comment: image ? size + entry.format.toUpperCase() + "  ·  " + entry.size : entry.kind === "link" ? I18n.tr("Link") : entry.kind === "color" ? I18n.tr("Color") : entry.kind === "path" ? I18n.tr("Path") : "",
            glyph: clipGlyphs[entry.kind],
            clip: entry,
            run: () => ClipboardService.copy(entry)
        };
    }

    // Only while the list is ranked by it: off, nothing is counted (what was
    // counted stays, for when it's turned on again)
    function _recordUsage(id: string) {
        if (!rankByUsage)
            return;
        const now = Date.now();
        const previous = usage.find(u => u.id === id);
        const updated = {
            id: id,
            count: (previous?.count ?? 0) + 1,
            last: now
        };
        const list = [updated, ...usage.filter(u => u.id !== id)];
        StateService.set("launcher.usage", list.slice(0, usageLimit));
    }

    // Actions run after the launcher is gone, so overlays they open (power
    // menu, screenshot, clipboard) get the keyboard and aren't captured
    property var _pendingRun: null

    Timer {
        id: runDelay
        interval: 300
        onTriggered: {
            const run = root._pendingRun;
            root._pendingRun = null;
            if (run)
                run();
        }
    }

    // --- Calculator: qalc runs a moment after typing stops ---

    onTermChanged: {
        if (mode.id === "files") {
            if (term === "") {
                fileItems = [];
                filesError = "";
                filesLoading = false;
            } else {
                fileDelay.restart();
            }
        }
        if (mode.id === "calc" && term !== "")
            calcDelay.restart();
        else if (term === "") {
            calcResult = "";
            calcError = "";
        }
        if (mode.id === "packages") {
            if (term === "") {
                packageItems = [];
                packageError = "";
                packageLoading = false;
            } else {
                packageDelay.restart();
            }
        }
    }

    Timer {
        id: calcDelay
        interval: 150
        onTriggered: {
            // One run at a time: try again once the current one is done
            if (calcProc.running) {
                restart();
                return;
            }
            calcProc.expression = root.term;
            calcProc.running = true;
        }
    }

    Process {
        id: calcProc

        property string expression

        // 127 = qalc isn't installed
        command: ["sh", "-c", "command -v qalc >/dev/null || exit 127; qalc -t -- \"$1\"", "sh", expression]

        stdout: StdioCollector {
            id: calcOut
        }

        onExited: code => {
            // A newer expression was typed meanwhile: its run comes next
            if (expression !== root.term)
                return;
            if (code === 127) {
                root.calcResult = "";
                root.calcError = I18n.tr("qalc isn't installed (package libqalculate)");
                return;
            }
            const lines = calcOut.text.trim().split("\n").filter(l => l.trim() !== "");
            const last = lines[lines.length - 1] ?? "";
            if (code !== 0 || last === "" || /^error/i.test(last)) {
                root.calcResult = "";
                root.calcError = last.replace(/^error:\s*/i, "") || I18n.tr("Can't calculate that");
                return;
            }
            root.calcError = "";
            root.calcResult = last;
            root.calcExpression = expression;
        }
    }

    // --- Recent files: the xbel list is read once per launcher open ---

    Process {
        id: recentProc
        command: ["python3", root.recentScript]
        stdout: StdioCollector {
            id: recentOut
        }
        stderr: StdioCollector {
            id: recentErr
        }
        onExited: code => {
            root.recentLoading = false;
            if (code !== 0) {
                root.recentError = recentErr.text.trim() || I18n.tr("Recent files unavailable");
                return;
            }
            const home = Quickshell.env("HOME");
            root.recentItems = recentOut.text.trim().split("\n").filter(line => line !== "").map(line => ({
                id: "recent-" + line,
                name: line.split("/").pop(),
                comment: line.startsWith(home + "/") ? "~/" + line.slice(home.length + 1) : line,
                glyph: "󰋚",
                filePath: line,
                run: () => Quickshell.execDetached(["xdg-open", line])
            }));
            root.recentError = "";
        }
    }

    // --- Files: fd runs a moment after typing stops ---

    Timer {
        id: fileDelay
        interval: 180
        onTriggered: {
            if (mode.id === "files" && term !== "")
                root.searchFiles(term);
        }
    }

    Process {
        id: fileProc

        stdout: StdioCollector {
            id: fileOut
        }
        stderr: StdioCollector {
            id: fileErr
        }

        onExited: code => {
            // A newer query is already waiting
            if (root.filesTerm !== root.term)
                return;
            root.filesLoading = false;
            if (code === 127) {
                root.fileItems = [];
                root.filesError = I18n.tr("fd isn't installed (package fd)");
                return;
            }
            if (code !== 0) {
                root.fileItems = [];
                root.filesError = fileErr.text.trim() || I18n.tr("File search failed");
                return;
            }
            const home = root.home;
            root.fileItems = fileOut.text.trim().split("\n").filter(line => line !== "").map(line => ({
                id: "file-" + line,
                name: line.split("/").pop(),
                comment: line.startsWith(home + "/") ? "~/" + line.slice(home.length + 1) : line,
                glyph: "󰈙",
                filePath: line,
                run: () => Quickshell.execDetached(["xdg-open", line])
            }));
            root.filesError = "";
        }
    }

    // --- Packages: pacman -Ss runs a moment after typing stops ---

    Timer {
        id: packageDelay
        interval: 300
        onTriggered: {
            if (mode.id === "packages" && term !== "")
                root.searchPackages(term);
        }
    }

    Process {
        id: packageProc

        stdout: StdioCollector {
            id: packageOut
        }
        stderr: StdioCollector {
            id: packageErr
        }

        onExited: code => {
            if (root.packageTerm !== root.term)
                return;
            root.packageLoading = false;
            if (code === 127) {
                root.packageItems = [];
                root.packageError = I18n.tr("pacman isn't available");
                return;
            }
            if (code !== 0) {
                root.packageItems = [];
                root.packageError = packageErr.text.trim() || I18n.tr("Package search failed");
                return;
            }
            const lines = packageOut.text.split("\n");
            const items = [];
            let current = null;
            for (const line of lines) {
                const header = line.match(/^(\S+)\/(\S+)\s+(\S+)/);
                if (header) {
                    current = {
                        id: "pkg-" + header[1] + "/" + header[2],
                        name: header[2],
                        comment: header[1] + " " + header[3] + (line.includes("[installed]") ? " · " + I18n.tr("installed") : ""),
                        glyph: "󰏗",
                        run: () => Quickshell.execDetached(AppsService.floatingTerminalArgv(["sudo", "pacman", "-S", "--needed", header[2]]))
                    };
                    items.push(current);
                } else if (current && line.startsWith(" ") && line.trim() !== "") {
                    current.comment += " · " + line.trim();
                }
                if (items.length >= 20)
                    break;
            }
            root.packageItems = items;
            root.packageError = "";
        }
    }

    // The history is read when the clipboard mode opens (not while typing)
    onModeIdChanged: {
        if (modeId === "clipboard" && visible)
            ClipboardService.refresh();
        if (modeId === "recent" && visible)
            loadRecent();
        if (modeId === "files") {
            if (term === "") {
                fileItems = [];
                filesError = "";
                filesLoading = false;
            } else {
                fileDelay.restart();
            }
        }
        if (modeId === "packages") {
            if (term === "") {
                packageItems = [];
                packageError = "";
                packageLoading = false;
            } else {
                packageDelay.restart();
            }
        }
    }

    // Reset selection and confirmation when the query or selection changes
    onQueryChanged: {
        selectedIndex = 0;
        pendingConfirm = "";
    }

    onSelectedIndexChanged: pendingConfirm = ""

    IpcHandler {
        target: "launcher"

        function open(): void {
            root.show();
        }

        function close(): void {
            root.hide();
        }

        function toggle(): void {
            root.toggle();
        }

        function mode(id: string): void {
            root.showMode(id);
        }

        function search(id: string, text: string): void {
            root.showQuery(id, text);
        }
    }
}

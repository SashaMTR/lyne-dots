pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "fuzzy.js" as Fuzzy

// State of the wallpaper picker (SUPER+B): which wallpapers it shows, in
// what order, and the one selected. Picking applies it and keeps the picker
// open to try others; the files and the applying itself are WallpaperService's
Singleton {
    id: root

    // ========================================================================
    // PROPERTIES
    // ========================================================================

    property bool visible: false

    // A shortcut opening something else closes this first
    Connections {
        target: WindowManagerService

        function onCloseRequested(except: string): void {
            if (except !== "WallpaperPicker")
                root.hide();
        }
    }

    // Screen edge it opens against: "bottom" or "top" (Settings › Wallpaper)
    readonly property string position: StateService.get("wallpaper.pickerPosition", "bottom")
    property string query: ""
    // Index into `items`
    property int selectedIndex: 0
    // move() goes round past an end (the picker's carousel loops)
    property bool wrap: false

    // "all" (the library, favorites first), "favorites" or "theme" (the
    // current theme's wallpapers). Saved, so it opens on the last one used
    property string filter: StateService.get("wallpaper.pickerFilter", "all")
    readonly property var filters: [
        {
            id: "all",
            label: I18n.tr("All"),
            icon: "\u{f02f9}"
        },
        {
            id: "favorites",
            label: I18n.tr("Favorites"),
            icon: "\u{f02d1}"
        },
        {
            id: "themes",
            label: I18n.tr("Themes"),
            icon: "\u{f03d8}"
        },
        {
            id: "theme",
            label: I18n.tr("This theme"),
            icon: "\u{f03d8}"
        }
    ]

    // Dominant colors of a wallpaper (three hex strings), cached. The picker
    // asks for the selected one; the script works on the cached thumbnail.
    property var palettes: ({})
    property string _palettePath: ""
    property string _runningPath: ""
    property string _palettePending: ""
    readonly property string paletteScript: Qt.resolvedUrl("../scripts/wallpaper-palette.sh").toString().replace("file://", "")

    function palette(path: string): var {
        if (!path)
            return [];
        const cached = palettes[path];
        if (cached !== undefined)
            return cached;
        _queuePalette(path);
        return [];
    }

    function _queuePalette(path: string) {
        if (paletteProc.running) {
            _palettePending = path;
            return;
        }
        // The thumbnail is small and exists for images and videos alike once
        // it has been made; for an image, fall back to the full still.
        const thumb = WallpaperService.thumbSource(path);
        const still = thumb !== "" ? thumb.replace("file://", "") : WallpaperService.posterOf(path);
        if (!still) {
            _palettePending = path;
            return;
        }
        _palettePath = path;
        _runningPath = path;
        paletteProc.command = [paletteScript, still];
        paletteProc.running = true;
    }

    function _storePalette(path: string, colors: var) {
        const next = Object.assign({}, palettes);
        next[path] = colors;
        palettes = next;
    }

    // Themes made from the wallpaper (auto mode) have no folder of their own
    readonly property string themeName: ThemeService.isAutoMode ? "" : ThemeService.currentThemeName
    // Files in themes/{themeName}/, listed on each open. Its own list, not
    // WallpaperService.themeWallpapers, which follows the theme open in
    // Settings › Theme
    property var themeWallpapers: []
    // Every generated theme wallpaper, for the Themes tab
    property var allThemeWallpapers: []

    readonly property var source: {
        switch (filter) {
        case "favorites":
            return WallpaperService.wallpapers.filter(w => WallpaperService.isFavorite(w));
        case "theme":
            return themeWallpapers;
        case "themes":
            return allThemeWallpapers;
        default:
            {
                const favorites = WallpaperService.wallpapers.filter(w => WallpaperService.isFavorite(w));
                return [...favorites, ...WallpaperService.wallpapers.filter(w => !WallpaperService.isFavorite(w))];
            }
        }
    }

    // Prepared names for the search (see fuzzy.js)
    readonly property var index: source.map(path => ({
                path: path,
                target: Fuzzy.prepare(displayName(path))
            }))

    // Search results as [{ path, positions }], best first; positions are the
    // matched chars of the name. Empty without a search
    readonly property var matches: {
        const terms = Fuzzy.normalize(query.trim()).text.split(/\s+/).filter(t => t !== "");
        if (terms.length === 0)
            return [];
        const results = [];
        for (const entry of index) {
            let total = 0;
            let positions = [];
            for (const t of terms) {
                const result = Fuzzy.score(t, entry.target, true);
                if (!result) {
                    total = -1;
                    break;
                }
                total += result.score;
                positions = positions.concat(result.positions);
            }
            if (total < 0)
                continue;
            // Favorites break ties
            results.push({
                path: entry.path,
                score: total + (WallpaperService.isFavorite(entry.path) ? 1 : 0),
                positions: positions
            });
        }
        return results.sort((a, b) => b.score - a.score || a.path.localeCompare(b.path));
    }

    // The wallpaper paths shown, in order
    readonly property var items: query.trim() === "" ? source : matches.map(m => m.path)

    readonly property string selectedPath: items[selectedIndex] ?? ""

    // Matched name chars per path, for highlighting
    readonly property var namePositions: matches.reduce((map, m) => {
        map[m.path] = m.positions;
        return map;
    }, {})

    // ========================================================================
    // PUBLIC FUNCTIONS
    // ========================================================================

    // File name without the extension
    function displayName(path: string): string {
        const name = WallpaperService.fileName(path);
        const dot = name.lastIndexOf(".");
        return dot > 0 ? name.substring(0, dot) : name;
    }

    // Name as styled text with the chars matched by the search in `color`
    function highlightedName(path: string, color): string {
        const name = displayName(path);
        const positions = new Set(namePositions[path] ?? []);
        const escape = c => c === "&" ? "&amp;" : c === "<" ? "&lt;" : c === ">" ? "&gt;" : c;
        let out = "";
        for (let i = 0; i < name.length; i++)
            out += positions.has(i) ? "<b><font color=\"" + color + "\">" + escape(name[i]) + "</font></b>" : escape(name[i]);
        return out;
    }

    function show() {
        query = "";
        const saved = StateService.get("wallpaper.pickerFilter", "all");
        filter = saved === "theme" && themeName === "" ? "all" : saved;
        WallpaperService.refreshWallpapers();
        _listThemeWallpapers();
        _listAllThemeWallpapers();
        visible = true;
        selectCurrent();
        _centerOnLoad = true;
        // Characters are cut out once per wallpaper, in the background: the
        // first apply then finds the outline ready instead of waiting.
        if (!warmProc.running)
            warmProc.running = true;
    }

    function hide() {
        visible = false;
        query = "";
        _centerOnLoad = false;
    }

    function toggle() {
        if (visible)
            hide();
        else
            show();
    }

    function setFilter(id: string) {
        if (id === "theme" && themeName === "")
            return;
        filter = id;
        StateService.set("wallpaper.pickerFilter", id);
        selectCurrent();
    }

    // Applies the wallpaper; the picker stays open to try others
    function apply(path: string) {
        if (!path || path === WallpaperService.currentWallpaper)
            return;
        console.log("[WallpaperPicker] Applying:", path);
        WallpaperService.setWallpaper(path);
    }

    function applySelected() {
        apply(selectedPath);
    }

    // Makes it the current theme's wallpaper (copied into its folder) and
    // applies it. WallpaperService shows the theme's copy itself when the
    // theme brings its wallpaper
    function useForTheme(path: string) {
        if (!path || themeName === "")
            return;
        WallpaperService.setThemeWallpaper(path, themeName);
        if (!WallpaperService.dynamicWallpaper)
            apply(path);
    }

    // The file dialog would open under the picker: close it first
    function addWallpapers() {
        hide();
        WallpaperService.addWallpapers(false);
    }

    function openSettings() {
        hide();
        SettingsService.open("wallpaper");
    }

    // --- Navigation ---

    function move(delta: int) {
        const n = items.length;
        if (wrap && n > 0)
            select(((selectedIndex + delta) % n + n) % n);
        else
            select(selectedIndex + delta);
    }

    function select(index: int) {
        _centerOnLoad = false;
        _clamp(index);
    }

    function selectFirst() {
        _centerOnLoad = false;
        selectedIndex = 0;
    }

    function selectLast() {
        select(items.length - 1);
    }

    // The wallpaper in use when it's shown, else the first one
    function selectCurrent() {
        selectedIndex = Math.max(0, items.indexOf(WallpaperService.currentWallpaper));
    }

    // ========================================================================
    // INTERNALS
    // ========================================================================

    function _clamp(index: int) {
        selectedIndex = Math.max(0, Math.min(items.length - 1, index));
    }

    function _listThemeWallpapers() {
        if (themeName === "") {
            themeWallpapers = [];
            return;
        }
        listThemeProc._buffer = [];
        listThemeProc.command = ["bash", "-c", "ls -1 \"$1\"/*.{" + WallpaperService.listGlob + "} 2>/dev/null | sort", "bash", WallpaperService.themeWallpaperDir + "/" + themeName];
        listThemeProc.running = true;
    }

    function _listAllThemeWallpapers() {
        listAllThemesProc._buffer = [];
        listAllThemesProc.command = ["bash", "-c", "ls -1 \"$1\"/*/*.{" + WallpaperService.listGlob + "} 2>/dev/null | sort", "bash", WallpaperService.themeWallpaperDir];
        listAllThemesProc.running = true;
    }

    Process {
        id: listAllThemesProc

        property var _buffer: []

        stdout: SplitParser {
            onRead: data => {
                if (data.trim() !== "")
                    listAllThemesProc._buffer.push(data.trim());
            }
        }
        onExited: {
            root.allThemeWallpapers = _buffer;
            if (root._centerOnLoad && root.filter === "themes") {
                const i = _buffer.indexOf(WallpaperService.currentWallpaper);
                if (i >= 0) {
                    root.selectedIndex = i;
                    root._heldPath = WallpaperService.currentWallpaper;
                }
            }
        }
    }

    // One outline pass over the library; the script's own lock makes a
    // second picker open a no-op while this one runs.
    Process {
        id: warmProc

        // Low priority: the cut-out is a background nicety, the picker is not.
        command: ["nice", "-n", "15", WallpaperService.wallfxScript, "warm", WallpaperService.wallpaperDir]
    }

    Process {
        id: paletteProc

        stdout: StdioCollector {
            onStreamFinished: {
                let colors = text.trim().split(/\s+/).filter(c => /^#[0-9a-fA-F]{6}$/.test(c)).slice(0, 3);
                if (colors.length === 0) {
                    root._storePalette(root._runningPath, []);
                    return;
                }
                const lum = c => parseInt(c.substring(1, 3), 16) * 0.299 + parseInt(c.substring(3, 5), 16) * 0.587 + parseInt(c.substring(5, 7), 16) * 0.114;
                colors = colors.slice().sort((a, b) => lum(a) - lum(b));
                while (colors.length < 3)
                    colors.push(colors[colors.length - 1]);
                root._storePalette(root._runningPath, colors);
            }
        }
        onExited: {
            root._palettePath = "";
            if (root._palettePending !== "") {
                const next = root._palettePending;
                root._palettePending = "";
                root._queuePalette(next);
            }
        }
    }

    // A video's poster or a thumbnail can appear after the palette was asked
    Connections {
        target: WallpaperService

        function onThumbsChanged() {
            if (root._palettePending !== "") {
                const next = root._palettePending;
                root._palettePending = "";
                root._queuePalette(next);
            }
        }

        function onPostersChanged() {
            if (root._palettePending !== "") {
                const next = root._palettePending;
                root._palettePending = "";
                root._queuePalette(next);
            }
        }
    }

    Process {
        id: listThemeProc

        property var _buffer: []

        stdout: SplitParser {
            onRead: data => {
                if (data.trim() !== "")
                    listThemeProc._buffer.push(data.trim());
            }
        }
        onExited: {
            root.themeWallpapers = _buffer;
            if (root._centerOnLoad && root.filter === "theme") {
                const i = _buffer.indexOf(WallpaperService.currentWallpaper);
                if (i >= 0) {
                    root.selectedIndex = i;
                    root._heldPath = WallpaperService.currentWallpaper;
                }
            }
        }
    }

    // Set on open until the selection is moved: the lists are read again
    // then, and the wallpaper in use gets centered once it's in them
    property bool _centerOnLoad: false

    // A new search starts at the best match
    onQueryChanged: {
        _centerOnLoad = false;
        selectedIndex = 0;
    }

    // The path selected last, so the selection follows it when the list
    // changes under it (a favorite moving to the front, files added)
    property string _heldPath: ""

    onSelectedIndexChanged: _heldPath = items[selectedIndex] ?? ""

    onItemsChanged: {
        const index = items.indexOf(_heldPath);
        if (index >= 0)
            selectedIndex = index;
        else
            _clamp(selectedIndex);
    }

    Connections {
        target: WallpaperService

        function onWallpapersChanged() {
            if (root._centerOnLoad && root.filter !== "theme")
                root.selectCurrent();
        }
    }

    // Wallpapers generated for the theme (from the empty Theme filter)
    Connections {
        target: WallpaperService

        function onThemeWallpapersGenerated(themeName: string, ok: bool) {
            if (themeName === root.themeName)
                root._listThemeWallpapers();
            if (root.visible)
                root._listAllThemeWallpapers();
        }
    }

    // A theme switch while open lists its wallpapers
    onThemeNameChanged: {
        if (visible)
            _listThemeWallpapers();
        if (themeName === "" && filter === "theme")
            filter = "all";
    }

    // ========================================================================
    // IPC — qs ipc call wallpapers toggle|open|close
    // ========================================================================

    IpcHandler {
        target: "wallpapers"

        function open(): void {
            root.show();
        }

        function close(): void {
            root.hide();
        }

        function toggle(): void {
            root.toggle();
        }

        function next(): void {
            root.move(1);
        }

        function prev(): void {
            root.move(-1);
        }

        function apply(): void {
            root.applySelected();
        }

        function setFilter(id: string): void {
            root.setFilter(id);
        }

        function paletteCache(): string {
            return JSON.stringify(root.palettes);
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.config
import "../../components/"

// Full-screen wallpaper selector (SUPER+B): the selected wallpaper blurred
// behind, category tabs, a large centered card with angled side cards, and
// the name, palette and position below. Arrows move, Enter applies, Escape
// closes; typing in the search field filters.
PanelWindow {
    id: root

    readonly property bool shown: WallpaperPickerService.visible
    readonly property string selectedPath: WallpaperPickerService.selectedPath
    readonly property string backdropPath: selectedPath !== "" ? selectedPath : WallpaperService.currentWallpaper
    // Reading the cache here makes the binding update when a palette lands
    readonly property var palette: {
        const cached = WallpaperPickerService.palettes[selectedPath];
        return cached !== undefined ? cached : WallpaperPickerService.palette(selectedPath);
    }
    readonly property var displayPalette: {
        if (palette.length >= 3)
            return palette;
        return [Config.backgroundColor, Config.surface2Color, Config.accentColor];
    }
    readonly property var filters: WallpaperPickerService.filters.filter(f => f.id !== "theme" || WallpaperPickerService.themeName !== "")
    readonly property int cardWidth: Math.round(Math.max(320, Math.min(width * 0.38, height * 0.78)))
    readonly property int cardHeight: Math.round(cardWidth * 9 / 16)

    // Color source used when applying: "auto" (matugen from the wallpaper)
    // or "preset:<theme>". Default is the Mono preset, matching the default
    // generated wallpaper.
    // Follow the selected wallpaper's brightness: dark themes on dark,
    // light themes on light. The fallback is the current theme's mode while
    // the palette is being read.
    readonly property bool wallpaperDark: {
        if (palette.length === 0)
            return ThemeService.isDarkMode;
        let sum = 0;
        for (let i = 0; i < palette.length; i++) {
            const c = Qt.color(palette[i]);
            sum += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b;
        }
        return sum / palette.length < 0.5;
    }
    readonly property string wallpaperScheme: wallpaperDark ? "dark" : "light"
    readonly property string defaultPreset: wallpaperDark ? "mono" : "mono-light"
    property string colorChoice: "auto"
    // Auto, Default (Mono) and every preset as visible swatch cards. Clicking
    // one applies its colors immediately so the change is seen right away.
    readonly property var colorOptions: {
        const out = [
            {
                id: "auto",
                label: I18n.tr("Auto"),
                kind: "auto"
            },
            {
                id: "preset:" + defaultPreset,
                label: I18n.tr("Default"),
                kind: "preset",
                theme: defaultPreset
            }
        ];
        const names = ThemeService.availableThemes;
        const want = wallpaperDark ? "dark" : "light";
        for (let i = 0; i < names.length; i++) {
            const name = names[i];
            if (name === defaultPreset)
                continue;
            if ((ThemeService.themePreviews[name]?.variant ?? "dark") !== want)
                continue;
            out.push({
                id: "preset:" + name,
                label: ThemeService.themePreviews[name]?.name ?? name,
                kind: "preset",
                theme: name
            });
        }
        return out;
    }

    visible: true
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs_wallpaper"
    WlrLayershell.keyboardFocus: WallpaperPickerService.visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function hide() {
        WallpaperPickerService.hide();
    }

    // Colors are applied live by selecting a swatch; applying sets the final
    // theme (in case nothing was clicked yet), then the wallpaper and closes.
    function applySelected() {
        const target = WallpaperPickerService.selectedPath;
        if (colorChoice === "auto") {
            ThemeService.setAutoMode(false);
            if (target !== "")
                ThemeService.runMatugen(target, wallpaperScheme);
        } else {
            const name = colorChoice.startsWith("preset:") ? colorChoice.substring(7) : defaultPreset;
            ThemeService.setPresetMode(name, true);
        }
        WallpaperPickerService.applySelected();
        hide();
    }

    function selectColor(action: string) {
        colorChoice = action;
        if (action === "auto") {
            ThemeService.setAutoMode(false);
            const path = WallpaperPickerService.selectedPath;
            if (path !== "")
                ThemeService.runMatugen(path, wallpaperScheme);
        } else {
            const name = action.startsWith("preset:") ? action.substring(7) : defaultPreset;
            ThemeService.setPresetMode(name, true);
        }
    }

    function syncColorChoice() {
        if (ThemeService.isAutoMode) {
            colorChoice = "auto";
        } else {
            const current = "preset:" + ThemeService.currentThemeName;
            colorChoice = colorOptions.some(o => o.id === current) ? current : "preset:" + defaultPreset;
        }
    }

    // While browsing in Auto, follow the selected wallpaper's colors and mode
    onSelectedPathChanged: {
        if (colorChoice === "auto" && selectedPath !== "")
            autoPreviewTimer.restart();
    }

    Timer {
        id: autoPreviewTimer

        interval: 450
        onTriggered: {
            if (colorChoice === "auto" && root.selectedPath !== "")
                ThemeService.runMatugen(root.selectedPath, root.wallpaperScheme);
        }
    }

    // Dark wallpaper -> only dark presets (and Mono default); light wallpaper
    // -> only light presets (and Mono Light). A palette that resolves later
    // refreshes Auto; a filtered-out preset falls back to the new Default
    // (without applying until the user clicks or validates).
    onWallpaperDarkChanged: {
        if (shown && colorChoice === "auto" && selectedPath !== "")
            ThemeService.runMatugen(selectedPath, wallpaperScheme);
    }

    onColorOptionsChanged: {
        if (!shown)
            return;
        if (colorChoice === "auto" && !ThemeService.isAutoMode) {
            syncColorChoice();
            return;
        }
        if (colorChoice !== "auto" && !colorOptions.some(o => o.id === colorChoice))
            colorChoice = "preset:" + defaultPreset;
    }

    function handleKey(event) {
        const ctrl = event.modifiers & Qt.ControlModifier;

        switch (event.key) {
        case Qt.Key_Escape:
            if (menu.opened)
                menu.close();
            else if (search.text !== "")
                search.text = "";
            else
                hide();
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            applySelected();
            break;
        case Qt.Key_Right:
        case Qt.Key_Down:
        case Qt.Key_Tab:
            WallpaperPickerService.move(1);
            break;
        case Qt.Key_Left:
        case Qt.Key_Up:
        case Qt.Key_Backtab:
            WallpaperPickerService.move(-1);
            break;
        case Qt.Key_PageUp:
            WallpaperPickerService.move(-5);
            break;
        case Qt.Key_PageDown:
            WallpaperPickerService.move(5);
            break;
        case Qt.Key_Home:
            WallpaperPickerService.selectFirst();
            break;
        case Qt.Key_End:
            WallpaperPickerService.selectLast();
            break;
        case Qt.Key_1:
        case Qt.Key_2:
        case Qt.Key_3:
        case Qt.Key_4:
            if (!(event.modifiers & Qt.AltModifier) || event.key - Qt.Key_1 >= filters.length)
                return;
            WallpaperPickerService.setFilter(filters[event.key - Qt.Key_1].id);
            break;
        case Qt.Key_L:
        case Qt.Key_N:
            if (!ctrl)
                return;
            WallpaperPickerService.move(1);
            break;
        case Qt.Key_H:
        case Qt.Key_P:
            if (!ctrl)
                return;
            WallpaperPickerService.move(-1);
            break;
        default:
            return;
        }
        event.accepted = true;
    }

    // Blurred wallpaper behind everything. The new image fades in once it has
    // loaded; the dark overlay keeps the text legible while it does.
    Image {
        id: backdrop

        anchors.fill: parent
        source: WallpaperService.stillSource(root.backdropPath)
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(256, 256)
        asynchronous: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: backdrop
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 64
        blur: 1.0
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.5
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.rgba(0, 0, 0, 0.15)
            }
            GradientStop {
                position: 0.45
                color: Qt.rgba(0, 0, 0, 0.25)
            }
            GradientStop {
                position: 1
                color: Qt.rgba(0, 0, 0, 0.75)
            }
        }
    }

    // Empty space closes the picker; the cards/tabs/search above take clicks
    MouseArea {
        anchors.fill: parent
        onClicked: root.hide()
    }

    Item {
        id: content

        anchors.fill: parent
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.985
        transformOrigin: Item.Center

        Behavior on opacity {
            NumberAnimation {
                duration: Config.animDurationLong
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: Config.animDurationLong
                easing.type: Easing.OutCubic
            }
        }

        // Category tabs
        Row {
            id: tabs

            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.round(root.height * 0.045)
            spacing: 26

            Repeater {
                model: root.filters

                Item {
                    required property var modelData

                    readonly property bool active: modelData.id === WallpaperPickerService.filter

                    width: tabLabel.implicitWidth + 30
                    height: 30

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: parent.active ? Qt.alpha(Config.textColor, 0.14) : (tabMouse.containsMouse ? Qt.alpha(Config.textColor, 0.06) : "transparent")
                        border.width: parent.active ? 1 : 0
                        border.color: Qt.alpha(Config.textColor, 0.18)

                        Behavior on color {
                            ColorAnimation {
                                duration: Config.animDurationShort
                            }
                        }
                    }

                    Text {
                        id: tabLabel

                        anchors.centerIn: parent
                        text: modelData.label.toLowerCase()
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeNormal
                        font.letterSpacing: 1.2
                        color: parent.active ? Config.textColor : Config.subtextColor
                    }

                    MouseArea {
                        id: tabMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: WallpaperPickerService.setFilter(modelData.id)
                    }
                }
            }
        }

        // Search, kept discreet at the bottom left
        Item {
            id: searchBox

            x: 56
            y: root.height - 58
            width: 260
            height: 30
            opacity: 0.85

            Text {
                id: searchIcon

                anchors.verticalCenter: parent.verticalCenter
                text: "\u{f0e09}"
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }

            Text {
                anchors.left: searchIcon.right
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                visible: search.text === ""
                text: I18n.tr("Search wallpapers…")
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.mutedColor
            }

            TextInput {
                id: search

                anchors.left: searchIcon.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                color: Config.textColor
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                selectByMouse: true
                onTextChanged: WallpaperPickerService.query = text
                Keys.onPressed: event => root.handleKey(event)
            }

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Qt.alpha(Config.textColor, 0.25)
            }
        }

        // Wallpaper carousel: the selected card in the middle
        WallpaperCarousel {
            id: carousel

            anchors.horizontalCenter: parent.horizontalCenter
            width: root.width
            height: root.cardHeight
            y: Math.round(root.height * 0.43 - height / 2)
            model: WallpaperPickerService.items
            currentIndex: WallpaperPickerService.selectedIndex
            tileWidth: root.cardWidth
            sideScale: 0.72
            sideRotation: 14
            onSelectRequested: index => WallpaperPickerService.select(index)
            onActivated: root.applySelected()
            onMenuRequested: (anchor, path) => menu.openAt(anchor, path)
        }

        // Name, palette and position under the selected card
        Column {
            id: footer

            visible: WallpaperPickerService.items.length > 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: carousel.y + carousel.height + Math.round(root.height * 0.025)
            width: Math.round(root.cardWidth * 0.92)
            spacing: 10

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: WallpaperPickerService.displayName(WallpaperPickerService.selectedPath)
                font.family: Config.font
                font.pixelSize: Config.fontSizeLarge
                font.bold: true
                color: Config.textColor
                elide: Text.ElideRight
            }

            Rectangle {
                width: parent.width
                height: 10
                radius: 5
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: root.displayPalette[0]
                    }
                    GradientStop {
                        position: 0.5
                        color: root.displayPalette[1]
                    }
                    GradientStop {
                        position: 1
                        color: root.displayPalette[2]
                    }
                }
            }

            RowLayout {
                width: parent.width
                spacing: 0

                Text {
                    Layout.fillWidth: true
                    text: root.displayPalette[0].toString().toUpperCase()
                    horizontalAlignment: Text.AlignLeft
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                }
                Text {
                    Layout.fillWidth: true
                    text: root.displayPalette[1].toString().toUpperCase()
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                }
                Text {
                    Layout.fillWidth: true
                    text: root.displayPalette[2].toString().toUpperCase()
                    horizontalAlignment: Text.AlignRight
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                }
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: (WallpaperPickerService.selectedIndex + 1) + " / " + WallpaperPickerService.items.length
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }

        }


        // Visible color presets: clicking one applies its palette live
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: footer.y + footer.height + 12
            visible: WallpaperPickerService.items.length > 0
            text: I18n.tr("Colors")
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            font.letterSpacing: 1.2
            color: Config.mutedColor
        }

        Flickable {
            id: colorStrip

            anchors.horizontalCenter: parent.horizontalCenter
            y: footer.y + footer.height + 36
            visible: WallpaperPickerService.items.length > 0
            width: Math.min(root.width - 48, colorOptionsRow.width)
            height: 72
            contentWidth: colorOptionsRow.width
            contentHeight: height
            interactive: contentWidth > width
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Row {
                id: colorOptionsRow

                spacing: 10

                Repeater {
                    model: root.colorOptions

                    Item {
                        id: colorOption

                        required property var modelData

                        readonly property bool selected: root.colorChoice === modelData.id
                        readonly property var preview: modelData.kind === "auto" ? ({
                                background: root.displayPalette[0],
                                accent: root.displayPalette[1],
                                text: root.displayPalette[2]
                            }) : (ThemeService.themePreviews[modelData.theme]?.palette ?? ({
                                background: Config.surface1Color,
                                accent: Config.accentColor,
                                text: Config.textColor
                            }))

                        width: 132
                        height: 68
                        scale: selected ? 1.04 : 1

                        Behavior on scale {
                            NumberAnimation {
                                duration: Config.animDurationShort
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 12
                            color: Qt.alpha(colorOption.preview.background, 0.95)
                            border.width: colorOption.selected ? 2 : 1
                            border.color: colorOption.selected ? Config.accentColor : Qt.alpha(Config.textColor, 0.18)

                            Column {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 6

                                Row {
                                    spacing: 5

                                    Rectangle {
                                        width: 16
                                        height: 16
                                        radius: 8
                                        color: colorOption.preview.background
                                        border.width: 1
                                        border.color: Qt.alpha(Config.textColor, 0.35)
                                    }
                                    Rectangle {
                                        width: 16
                                        height: 16
                                        radius: 8
                                        color: colorOption.preview.accent
                                    }
                                    Rectangle {
                                        width: 16
                                        height: 16
                                        radius: 8
                                        color: colorOption.preview.text
                                    }
                                }

                                Text {
                                    width: parent.width
                                    text: modelData.label
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                    lineHeight: 0.9
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeSmall
                                    font.bold: colorOption.selected
                                    color: colorOption.preview.text
                                }
                            }

                            Text {
                                visible: colorOption.selected
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 8
                                text: "\u{f012c}"
                                font.family: Config.font
                                font.pixelSize: Config.fontSizeSmall
                                color: colorOption.preview.accent
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectColor(modelData.id)
                        }
                    }
                }
            }
        }

        // Add downloaded wallpapers from anywhere, not only the empty state
        Item {
            id: addWallpapersButton

            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 48
            width: addWallpapersRow.width
            height: 26

            Row {
                id: addWallpapersRow

                anchors.centerIn: parent
                spacing: 7

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "\u{f087c}"
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: I18n.tr("Add wallpapers")
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                }
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: WallpaperPickerService.addWallpapers()
            }
        }

        // Nothing to show, with a way out when there is one
        Column {
            id: empty

            readonly property bool searching: WallpaperPickerService.query.trim() !== ""
            readonly property string filter: WallpaperPickerService.filter
            readonly property bool generating: WallpaperService.generatingFor === WallpaperPickerService.themeName

            visible: WallpaperPickerService.items.length === 0
            anchors.centerIn: parent
            width: root.cardWidth
            spacing: Config.spacing * 2

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: {
                    if (empty.searching)
                        return I18n.tr("No wallpaper matches “%1”", WallpaperPickerService.query.trim());
                    if (empty.filter === "favorites")
                        return I18n.tr("No favorites yet: right click a wallpaper to add it");
                    if (empty.filter === "theme")
                        return I18n.translate(WallpaperService.generateErrors[WallpaperPickerService.themeName] ?? I18n.noop("This theme has no wallpapers yet"));
                    return I18n.tr("No wallpapers in ~/.local/wallpapers");
                }
                font.family: Config.font
                font.pixelSize: Config.fontSizeNormal
                color: Config.subtextColor
            }

            ActionButton {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !empty.searching && empty.filter === "all"
                icon: "\u{f087c}"
                text: I18n.tr("Add wallpapers")
                onClicked: WallpaperPickerService.addWallpapers()
            }

            ActionButton {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !empty.searching && empty.filter === "theme"
                enabled: WallpaperService.generatingFor === ""
                icon: "\u{f0674}"
                text: empty.generating ? I18n.tr("Generating…") : I18n.tr("Generate lyne-dots wallpaper")
                onClicked: WallpaperService.generateThemeWallpapers(WallpaperPickerService.themeName)
            }
        }
    }

    // Wallpaper menu: favorite, make it the current theme's, open Settings
    ContextMenu {
        id: menu

        readonly property bool isFavorite: typeof target === "string" && WallpaperService.isFavorite(target)
        readonly property string themeLabel: ThemeService.themePreviews[WallpaperPickerService.themeName]?.name ?? WallpaperPickerService.themeName

        items: [
            {
                label: isFavorite ? I18n.tr("Remove from favorites") : I18n.tr("Add to favorites"),
                icon: isFavorite ? "\u{f02d5}" : "\u{f02d1}",
                action: "favorite"
            },
            {
                label: I18n.tr("Use for %1", themeLabel),
                icon: "\u{f03d8}",
                action: "useForTheme",
                hidden: WallpaperPickerService.themeName === ""
            },
            {
                label: I18n.tr("Open in Settings"),
                icon: "\u{f0493}",
                action: "settings"
            }
        ].filter(item => !item.hidden)

        onTriggered: (action, path) => {
            switch (action) {
            case "favorite":
                WallpaperService.toggleFavorite(path);
                break;
            case "useForTheme":
                WallpaperPickerService.useForTheme(path);
                break;
            case "settings":
                WallpaperPickerService.openSettings();
                break;
            }
        }
    }

    onShownChanged: {
        if (shown) {
            syncColorChoice();
            Qt.callLater(() => search.forceActiveFocus());
        } else {
            search.text = "";
        }
    }

    Component.onCompleted: {
        WindowManagerService.popupMapped("WallpaperPicker");
        if (shown) {
            syncColorChoice();
            Qt.callLater(() => search.forceActiveFocus());
        }
    }
    Component.onDestruction: WindowManagerService.popupUnmapped("WallpaperPicker")

}

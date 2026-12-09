pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.services
import "../../components/"
import "../notifications/"

// Full-height sidebar overlay, opened from the keybind or Quick Settings.
// It slides in over a dimmed desktop and closes with Escape or a click
// outside. The panel is a Material 3 Expressive surface: large rounded
// corners, tonal cards, spring motion and a wallpaper-derived accent.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: panelWindow

            required property var modelData

            readonly property bool openedHere: SidebarService.open && SidebarService.screen === modelData.name
            readonly property int margin: Math.round(Config.spacing * 2)
            readonly property bool barTop: !Config.barVertical && !Config.barOnBottom
            readonly property bool barBottom: !Config.barVertical && Config.barOnBottom
            readonly property int panelWidth: Math.min(SidebarService.width, width - margin * 2)
            readonly property int panelTop: barTop ? Math.max(Config.barReservedHeight, Config.barHeight + Config.barMargin * 2) + margin : margin
            readonly property int panelHeight: height - panelTop - (barBottom ? Config.barReservedHeight + margin : margin)
            readonly property real panelX: {
                const p = Math.min(1, progress);
                const travel = panelWidth + margin * 2;
                return SidebarService.side === "left" ? -panelWidth - margin + travel * p : width + margin - travel * p;
            }
            readonly property var rootDisk: SystemMonitorService.disks.find(d => d.mount === "/") ?? null

            property bool shown: false
            property real progress: 0
            // Quick-control pagination: 2x2 tiles at a time
            property int togglePage: 0
            readonly property int togglePageSize: 4
            readonly property int togglePageCount: Math.max(1, Math.ceil(SidebarService.availableToggleIds.length / togglePageSize))
            readonly property var togglePageIds: SidebarService.availableToggleIds.slice(togglePage * togglePageSize, togglePage * togglePageSize + togglePageSize)

            screen: modelData
            visible: shown
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"
            exclusiveZone: -1
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            WlrLayershell.namespace: "qs_sidebar"

            onOpenedHereChanged: sync()
            onShownChanged: {
                if (shown) {
                    keyCatcher.forceActiveFocus();
                    WeatherService.refresh(false);
                    togglePage = 0;
                }
            }

            Component.onCompleted: sync()

            Connections {
                target: SidebarService

                function onOpenChanged() {
                    panelWindow.sync();
                }

                function onScreenChanged() {
                    panelWindow.sync();
                }

                function onAvailableToggleIdsChanged() {
                    panelWindow.togglePage = 0;
                }
            }

            Connections {
                target: Config

                function onSidebarEnabledChanged() {
                    if (!Config.sidebarEnabled)
                        SidebarService.hide();
                }
            }

            Connections {
                target: LockService

                function onLockedChanged() {
                    if (LockService.locked)
                        SidebarService.hide();
                }
            }

            Connections {
                target: ScreensaverService

                function onVisibleChanged() {
                    if (ScreensaverService.visible)
                        SidebarService.hide();
                }
            }

            function sync(): void {
                if (openedHere) {
                    closeAnim.stop();
                    if (!shown)
                        shown = true;
                    openAnim.restart();
                } else if (shown) {
                    openAnim.stop();
                    closeAnim.restart();
                }
            }

            function openNotifications(): void {
                SidebarService.hide();
                NotificationService.toggleHistory(panelWindow.screen.name);
            }

            function openQuickSettings(page: string): void {
                const screenName = panelWindow.screen.name;
                SidebarService.hide();
                QuickSettingsService.open(page, screenName);
            }

            function nextTogglePage(): void {
                panelWindow.togglePage = (panelWindow.togglePage + 1) % panelWindow.togglePageCount;
            }

            function previousTogglePage(): void {
                panelWindow.togglePage = (panelWindow.togglePage - 1 + panelWindow.togglePageCount) % panelWindow.togglePageCount;
            }

            function runShortcut(action: string): void {
                SidebarService.hide();
                switch (action) {
                case "screenshot":
                    ShortcutService.screenshotRequested();
                    break;
                case "clipboard":
                    LauncherService.showMode("clipboard");
                    break;
                case "wallpaper":
                    SettingsService.open("wallpaper");
                    break;
                case "theme":
                    SettingsService.open("theme");
                    break;
                case "keybinds":
                    SettingsService.open("keybinds");
                    break;
                case "lock":
                    LockService.lock();
                    break;
                case "settings":
                    SettingsService.open("");
                    break;
                case "power":
                    PowerService.show();
                    break;
                }
            }

            SpringAnimation {
                id: openAnim

                target: panelWindow
                property: "progress"
                to: 1
                spring: 2.8
                damping: 0.34
                epsilon: 0.001
            }

            NumberAnimation {
                id: closeAnim

                target: panelWindow
                property: "progress"
                to: 0
                duration: Config.animDuration
                easing.type: Easing.InCubic
                onFinished: {
                    if (!panelWindow.openedHere)
                        panelWindow.shown = false;
                }
            }

            // Dim the desktop and close on a click outside the panel
            Rectangle {
                anchors.fill: parent
                color: Qt.rgba(0, 0, 0, 0.44 * Math.min(1, panelWindow.progress))

                MouseArea {
                    anchors.fill: parent
                    onClicked: SidebarService.hide()
                }
            }

            Rectangle {
                id: panel

                x: panelWindow.panelX
                y: panelWindow.panelTop
                width: panelWindow.panelWidth
                height: panelWindow.panelHeight
                radius: 32
                opacity: Math.min(1, panelWindow.progress * 1.15)
                scale: 0.97 + 0.03 * Math.min(1, panelWindow.progress)
                transformOrigin: Item.Center
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: Qt.alpha(Config.surface0Color, 0.92)
                    }
                    GradientStop {
                        position: 0.86
                        color: Qt.alpha(Config.surface0Color, 0.92)
                    }
                    GradientStop {
                        position: 1
                        color: "transparent"
                    }
                }

                // A soft accent wash at the top, like the M3E elevation tint
                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: 190
                    radius: panel.radius
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: Qt.alpha(Config.accentColor, 0.20)
                        }
                        GradientStop {
                            position: 1
                            color: "transparent"
                        }
                    }
                }

                // Swallow clicks on the panel background; the content is above
                MouseArea {
                    anchors.fill: parent
                }

                Rectangle {
                    id: contentFadeMask

                    x: flick.x
                    y: flick.y
                    width: flick.width
                    height: flick.height
                    visible: false
                    layer.enabled: true
                    gradient: Gradient {
                        GradientStop {
                            position: 0
                            color: "white"
                        }
                        GradientStop {
                            position: 0.86
                            color: "white"
                        }
                        GradientStop {
                            position: 1
                            color: "transparent"
                        }
                    }
                }

                Flickable {
                    id: flick

                    x: Config.padding * 2
                    y: Config.padding * 2
                    width: parent.width - Config.padding * 4
                    height: parent.height - Config.padding * 4
                    contentWidth: width
                    contentHeight: content.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true
                    layer.enabled: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: contentFadeMask
                        maskThresholdMin: 0
                        maskSpreadAtMin: 1
                    }
                    ScrollBar.vertical: QsScrollBar {
                        autoHide: true
                    }

                    SmoothWheel {
                        flickable: flick
                    }

                    ColumnLayout {
                        id: content

                        width: flick.width
                        spacing: Config.spacing

                        // ================= HEADER =================
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Config.spacing + Config.padding

                            Item {
                                implicitWidth: Config.fontSizeIconLarge * 1.8
                                implicitHeight: implicitWidth

                                ClippingRectangle {
                                    anchors.fill: parent
                                    radius: width / 2
                                    color: Qt.alpha(Config.accentColor, 0.18)

                                    Image {
                                        id: avatar

                                        anchors.fill: parent
                                        visible: status === Image.Ready
                                        source: ProfileService.avatar !== "" ? "file://" + ProfileService.avatar : ""
                                        fillMode: Image.PreserveAspectCrop
                                        sourceSize: Qt.size(width * 2, height * 2)
                                        asynchronous: true
                                    }

                                    Text {
                                        anchors.centerIn: parent
                                        visible: !avatar.visible
                                        text: "\u{f0004}"
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeIcon
                                        color: Config.accentColor
                                    }
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: width / 2
                                    color: "transparent"
                                    border.width: 1
                                    border.color: Qt.alpha(Config.accentColor, 0.45)
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                Text {
                                    Layout.fillWidth: true
                                    text: Quickshell.env("USER")
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeLarge
                                    font.bold: true
                                    color: Config.textColor
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: SystemMonitorService.hostname + " · " + SystemMonitorService.uptime
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeSmall
                                    color: Config.subtextColor
                                    elide: Text.ElideRight
                                }
                            }

                            Rectangle {
                                visible: BatteryService.hasBattery
                                implicitWidth: batteryChip.implicitWidth + Config.padding * 2
                                implicitHeight: Config.fontSizeIconSmall * 1.7
                                radius: height / 2
                                color: Qt.alpha(Config.surface1Color, 0.55)

                                RowLayout {
                                    id: batteryChip

                                    anchors.centerIn: parent
                                    spacing: Config.padding

                                    Text {
                                        text: BatteryService.getBatteryIcon()
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeIconSmall
                                        color: BatteryService.percentage < 20 ? Config.errorColor : Config.textColor
                                    }

                                    Text {
                                        text: BatteryService.percentage + "%"
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeSmall
                                        font.bold: true
                                        color: Config.textColor
                                    }
                                }
                            }

                            ActionButton {
                                icon: "✕"
                                size: 30
                                baseColor: Qt.alpha(Config.surface1Color, 0.55)
                                hoverColor: Qt.alpha(Config.errorColor, 0.22)
                                textColor: Config.subtextColor
                                hoverTextColor: Config.errorColor
                                onClicked: SidebarService.hide()
                            }
                        }

                        // The same quick actions as the Quick Settings menu
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: 2
                            spacing: Config.padding

                            Repeater {
                                model: [
                                    {
                                        icon: "󰹑",
                                        action: "screenshot"
                                    },
                                    {
                                        icon: "󰅌",
                                        action: "clipboard"
                                    },
                                    {
                                        icon: "󰸉",
                                        action: "wallpaper"
                                    },
                                    {
                                        icon: "󰏘",
                                        action: "theme"
                                    },
                                    {
                                        icon: "󰌌",
                                        action: "keybinds"
                                    },
                                    {
                                        icon: "󰌾",
                                        action: "lock"
                                    },
                                    {
                                        icon: "󰒓",
                                        action: "settings"
                                    },
                                    {
                                        icon: "⏻",
                                        action: "power"
                                    }
                                ]

                                ActionButton {
                                    required property var modelData

                                    Layout.fillWidth: true
                                    icon: modelData.icon
                                    size: 30
                                    baseColor: Qt.alpha(Config.surface1Color, 0.45)
                                    hoverColor: Qt.alpha(Config.accentColor, 0.18)
                                    textColor: Config.subtextColor
                                    hoverTextColor: Config.accentColor
                                    onClicked: panelWindow.runShortcut(modelData.action)
                                }
                            }
                        }

                        // Big clock and weather, the M3E display type
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: 2
                            spacing: Config.spacing

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                SystemClock {
                                    id: clock

                                    precision: SystemClock.Minutes
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: Qt.formatDateTime(clock.date, "hh:mm")
                                    font.family: Config.font
                                    font.pixelSize: Math.round(Config.fontSizeIconLarge * 1.65)
                                    font.bold: true
                                    color: Config.textColor
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: I18n.capitalize(TimeService.format(I18n.trc("date format", "dddd, d MMMM")))
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeNormal
                                    color: Config.subtextColor
                                    elide: Text.ElideRight
                                }
                            }

                            ColumnLayout {
                                visible: WeatherService.available
                                Layout.alignment: Qt.AlignRight | Qt.AlignTop
                                spacing: 2

                                RowLayout {
                                    Layout.alignment: Qt.AlignRight
                                    spacing: Config.padding

                                    Text {
                                        text: WeatherService.current ? WeatherService.icon(WeatherService.current.code, WeatherService.current.isDay) : "󰖐"
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeIconLarge
                                        color: Config.accentColor
                                    }

                                    Text {
                                        text: (WeatherService.current?.temp ?? 0) + "°"
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeIconLarge
                                        font.bold: true
                                        color: Config.textColor
                                    }
                                }

                                Text {
                                    Layout.alignment: Qt.AlignRight
                                    text: WeatherService.current ? WeatherService.description(WeatherService.current.code) : ""
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeSmall
                                    color: Config.subtextColor
                                }

                                Text {
                                    Layout.alignment: Qt.AlignRight
                                    text: WeatherService.location
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeSmall - 1
                                    color: Config.subtextColor
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        // ================= QUICK CONTROLS =================
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: Config.spacing
                            spacing: Config.spacing

                            SectionTitle {
                                Layout.fillWidth: true
                                Layout.topMargin: 0
                                text: I18n.tr("Quick controls")
                            }

                            Row {
                                spacing: 3

                                Repeater {
                                    model: panelWindow.togglePageCount

                                    Rectangle {
                                        required property int index

                                        width: 5
                                        height: 5
                                        radius: 2.5
                                        color: index === panelWindow.togglePage ? Config.accentColor : Qt.alpha(Config.textColor, 0.25)
                                    }
                                }
                            }

                            ActionButton {
                                visible: panelWindow.togglePageCount > 1
                                icon: "…"
                                size: 32
                                iconSize: Config.fontSizeNormal
                                baseColor: Qt.alpha(Config.surface1Color, 0.55)
                                hoverColor: Qt.alpha(Config.accentColor, 0.18)
                                textColor: Config.subtextColor
                                hoverTextColor: Config.accentColor
                                onClicked: panelWindow.nextTogglePage()
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: Config.spacing
                            rowSpacing: Config.spacing

                            Repeater {
                                model: panelWindow.togglePageIds

                                ToggleTile {
                                    id: toggleTile
                                }
                            }

                            WheelHandler {
                                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                onWheel: function(event) {
                                    if (panelWindow.togglePageCount <= 1)
                                        return;
                                    if (event.angleDelta.y < 0 || event.angleDelta.x > 0)
                                        panelWindow.nextTogglePage();
                                    else
                                        panelWindow.previousTogglePage();
                                    event.accepted = true;
                                }
                            }
                        }

                        // ================= AUDIO =================
                        SectionTitle {
                            text: I18n.tr("Audio")
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: audioColumn.implicitHeight + Config.padding * 4
                            radius: 24
                            color: Qt.alpha(Config.surface1Color, 0.45)

                            ColumnLayout {
                                id: audioColumn

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Config.padding * 2
                                spacing: Config.spacing

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Config.padding + 2

                                    Text {
                                        text: AudioService.systemIcon
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeIconSmall
                                        color: Config.accentColor
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            Layout.fillWidth: true
                                            text: I18n.tr("Output")
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall
                                            font.bold: true
                                            color: Config.textColor
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: AudioService.deviceName(AudioService.sink)
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall - 2
                                            color: Config.subtextColor
                                            elide: Text.ElideRight
                                        }
                                    }

                                    ActionButton {
                                        icon: "›"
                                        size: 28
                                        baseColor: Qt.alpha(Config.surface1Color, 0.55)
                                        hoverColor: Qt.alpha(Config.accentColor, 0.18)
                                        onClicked: panelWindow.openQuickSettings("sound")
                                    }
                                }

                                QsSlider {
                                    Layout.fillWidth: true
                                    icon: AudioService.systemIcon
                                    value: AudioService.volume
                                    to: AudioService.maxVolume
                                    stepSize: AudioService.volumeStep
                                    fillColor: AudioService.muted ? Config.surface3Color : Config.accentColor
                                    wheelEnabled: false
                                    onMoved: val => AudioService.setVolume(val)
                                    onIconClicked: AudioService.toggleMute()
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    visible: AudioService.sourceReady
                                    spacing: Config.padding + 2
                                    Layout.topMargin: Config.padding

                                    Text {
                                        text: AudioService.sourceIcon
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeIconSmall
                                        color: Config.accentColor
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            Layout.fillWidth: true
                                            text: I18n.tr("Microphone")
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall
                                            font.bold: true
                                            color: Config.textColor
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: AudioService.deviceName(AudioService.source)
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall - 2
                                            color: Config.subtextColor
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                QsSlider {
                                    Layout.fillWidth: true
                                    visible: AudioService.sourceReady
                                    icon: AudioService.sourceIcon
                                    value: AudioService.sourceVolume
                                    fillColor: AudioService.sourceMuted ? Config.surface3Color : Config.accentColor
                                    wheelEnabled: false
                                    onMoved: val => AudioService.setSourceVolume(val)
                                    onIconClicked: AudioService.toggleSourceMute()
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.topMargin: Config.padding
                                    visible: BrightnessService.available
                                    spacing: Config.padding + 2

                                    Text {
                                        text: BrightnessService.iconFor(BrightnessService.current ? BrightnessService.current.brightness : 1)
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeIconSmall
                                        color: Config.accentColor
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            Layout.fillWidth: true
                                            text: I18n.tr("Brightness")
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall
                                            font.bold: true
                                            color: Config.textColor
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: BrightnessService.current ? BrightnessService.current.label : ""
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall - 2
                                            color: Config.subtextColor
                                            elide: Text.ElideRight
                                        }
                                    }

                                    Text {
                                        text: BrightnessService.current ? Math.round(BrightnessService.current.brightness * 100) + "%" : ""
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeSmall
                                        font.bold: true
                                        color: Config.subtextColor
                                    }
                                }

                                QsSlider {
                                    Layout.fillWidth: true
                                    visible: BrightnessService.available
                                    icon: BrightnessService.iconFor(BrightnessService.current ? BrightnessService.current.brightness : 1)
                                    value: BrightnessService.current ? BrightnessService.current.brightness : 0
                                    fillColor: Config.accentColor
                                    wheelEnabled: false
                                    onMoved: val => {
                                        if (BrightnessService.current)
                                            BrightnessService.current.set(val);
                                    }
                                }
                            }
                        }

                        // ================= MEDIA =================
                        SectionTitle {
                            text: I18n.tr("Now playing")
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            visible: MprisService.hasPlayer
                            implicitHeight: mediaColumn.implicitHeight + Config.padding * 4
                            radius: 24
                            color: Qt.alpha(Config.surface1Color, 0.55)
                            border.width: 1
                            border.color: Qt.alpha(Config.textColor, 0.06)

                            ColumnLayout {
                                id: mediaColumn

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Config.padding * 2
                                spacing: Config.spacing

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Config.spacing + Config.padding

                                    ClippingRectangle {
                                        Layout.preferredWidth: Config.fontSizeIconLarge * 2
                                        Layout.preferredHeight: Layout.preferredWidth
                                        radius: 16
                                        color: Qt.alpha(Config.accentColor, 0.15)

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
                                            font.pixelSize: Config.fontSizeIcon
                                            color: Config.subtextColor
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            Layout.fillWidth: true
                                            text: MprisService.title
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeNormal
                                            font.bold: true
                                            color: Config.textColor
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: MprisService.artist
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall
                                            color: Config.subtextColor
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                MediaProgress {
                                    Layout.fillWidth: true
                                    wavy: true
                                    timeFontSize: Config.fontSizeSmall - 2
                                }

                                MediaControls {
                                    Layout.alignment: Qt.AlignHCenter
                                    round: true
                                    playSize: Config.fontSizeIconSmall * 1.8
                                    spacing: Config.padding
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            visible: !MprisService.hasPlayer
                            implicitHeight: emptyMedia.implicitHeight + Config.padding * 4
                            radius: 24
                            color: Qt.alpha(Config.surface1Color, 0.45)

                            RowLayout {
                                id: emptyMedia

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Config.padding * 2
                                spacing: Config.spacing

                                Text {
                                    text: "󰝚"
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeIcon
                                    color: Config.subtextColor
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: I18n.tr("Nothing playing")
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeNormal
                                    color: Config.subtextColor
                                }
                            }
                        }

                        // ================= SYSTEM =================
                        SectionTitle {
                            text: I18n.tr("System")
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: systemGrid.implicitHeight + Config.padding * 4
                            radius: 24
                            color: Qt.alpha(Config.surface1Color, 0.45)

                            GridLayout {
                                id: systemGrid

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: Config.padding * 2
                                columns: 2
                                columnSpacing: Config.spacing
                                rowSpacing: Config.spacing

                                Stat {
                                    label: "CPU"
                                    value: SystemMonitorService.cpuUsage
                                    detail: SystemMonitorService.cpuTemp > 0 ? SystemMonitorService.cpuTemp + "°C" : SystemMonitorService.cpuFreq + " GHz"
                                }

                                Stat {
                                    label: I18n.tr("Memory")
                                    value: SystemMonitorService.memUsage
                                    detail: SystemMonitorService.formatGiB(SystemMonitorService.memUsed) + " GiB"
                                }

                                Stat {
                                    visible: SystemMonitorService.gpuType !== "unknown"
                                    label: "GPU"
                                    value: SystemMonitorService.gpuSleeping ? 0 : SystemMonitorService.gpuUsage
                                    detail: SystemMonitorService.gpuSleeping ? I18n.tr("Asleep") : SystemMonitorService.gpuTemp > 0 ? SystemMonitorService.gpuTemp + "°C" : ""
                                }

                                Stat {
                                    visible: SystemMonitorService.gpuType === "unknown" && BatteryService.hasBattery
                                    label: I18n.tr("Battery")
                                    value: BatteryService.percentage
                                    detail: BatteryService.timeText
                                }

                                Stat {
                                    visible: SystemMonitorService.gpuType === "unknown" && !BatteryService.hasBattery && panelWindow.rootDisk !== null
                                    label: I18n.tr("Disk")
                                    value: panelWindow.rootDisk?.usage ?? 0
                                    detail: panelWindow.rootDisk ? SystemMonitorService.formatGiB(panelWindow.rootDisk.total - panelWindow.rootDisk.used) + " GiB" : ""
                                }

                                Stat {
                                    label: I18n.tr("Network")
                                    icon: "󰛳"
                                    detail: "↓ " + SystemMonitorService.formatSpeed(SystemMonitorService.netDown) + "  ↑ " + SystemMonitorService.formatSpeed(SystemMonitorService.netUp)
                                }
                            }
                        }

                        // ================= NOTIFICATIONS =================
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: Config.spacing
                            spacing: Config.spacing

                            SectionTitle {
                                Layout.fillWidth: true
                                Layout.topMargin: 0
                                text: I18n.tr("Notifications") + (NotificationService.count > 0 ? " · " + NotificationService.count : "")
                            }

                            ActionButton {
                                visible: NotificationService.count > 0
                                icon: "\u{f01b4}"
                                size: 28
                                baseColor: Qt.alpha(Config.errorColor, 0.12)
                                hoverColor: Qt.alpha(Config.errorColor, 0.24)
                                textColor: Config.errorColor
                                hoverTextColor: Config.errorColor
                                onClicked: NotificationService.clearAll()
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: NotificationService.count === 0
                            text: I18n.tr("No notifications")
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall
                            color: Config.subtextColor
                        }

                        Repeater {
                            model: NotificationService.list.slice(0, 3)

                            Rectangle {
                                id: notificationRow

                                required property var modelData

                                Layout.fillWidth: true
                                implicitHeight: 58
                                radius: 18
                                color: notificationMouse.containsMouse ? Qt.alpha(Config.surface2Color, 0.75) : Qt.alpha(Config.surface1Color, 0.35)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Config.padding * 2
                                    anchors.rightMargin: Config.padding * 2
                                    spacing: Config.spacing

                                    NotificationIcon {
                                        notif: notificationRow.modelData
                                        size: 34
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            Layout.fillWidth: true
                                            text: notificationRow.modelData.appName + " · " + NotificationService.relativeTime(notificationRow.modelData.time)
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall - 1
                                            color: Config.subtextColor
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: notificationRow.modelData.summary
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall
                                            font.bold: true
                                            color: Config.textColor
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: notificationRow.modelData.body
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall - 1
                                            color: Config.subtextColor
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                MouseArea {
                                    id: notificationMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: panelWindow.openNotifications()
                                }
                            }
                        }

                    }
                }
            }

            // Escape closes the sidebar; the focus item is invisible and
            // only exists while the panel is mapped
            Item {
                id: keyCatcher

                anchors.fill: parent
                focus: true

                Keys.onEscapePressed: SidebarService.hide()
            }

            // CPU/GPU/network sampling only while the sidebar is open
            Watcher {
                service: SystemMonitorService
                hold: "watch"
                active: panelWindow.shown
            }
        }
    }

    // ================= COMPONENTS =================

    component SectionTitle: Text {
        Layout.fillWidth: true
        Layout.topMargin: Config.spacing
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        font.bold: true
        font.capitalization: Font.AllUppercase
        color: Config.subtextColor
    }

    component ToggleTile: Rectangle {
        id: tile

        required property string modelData

        readonly property var info: SidebarService.tile(tile.modelData)

        visible: info !== null
        Layout.fillWidth: true
        Layout.preferredHeight: 98
        radius: 22
        color: info && info.active ? Qt.alpha(Config.accentColor, 0.18) : Qt.alpha(Config.surface1Color, 0.55)
        border.width: info && info.active ? 1 : 0
        border.color: Qt.alpha(Config.accentColor, 0.55)
        scale: tileMouse.pressed ? 0.97 : 1

        Behavior on color {
            enabled: !Config.themeTransitioning
            ColorAnimation {
                duration: Config.animDurationShort
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: Config.animDurationShort
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Config.padding * 2
            spacing: Config.padding

            Rectangle {
                implicitWidth: Config.fontSizeIconSmall * 1.8
                implicitHeight: implicitWidth
                radius: width / 2
                color: tile.info && tile.info.active ? Config.accentColor : Qt.alpha(Config.textColor, 0.08)

                Text {
                    anchors.centerIn: parent
                    text: tile.info ? tile.info.icon : ""
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIconSmall
                    color: tile.info && tile.info.active ? Config.textReverseColor : Config.textColor
                }
            }

            Text {
                Layout.fillWidth: true
                text: tile.info ? tile.info.label : ""
                font.family: Config.font
                font.pixelSize: Config.fontSizeNormal
                font.bold: true
                color: Config.textColor
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: tile.info ? tile.info.status : ""
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall - 1
                color: Config.subtextColor
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: tileMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (tile.info)
                    tile.info.toggle();
            }
        }
    }

    component Stat: RowLayout {
        id: stat

        property string label: ""
        property real value: 0
        property string detail: ""
        property string icon: ""

        Layout.fillWidth: true
        spacing: Config.padding + 2

        ProgressRing {
            visible: stat.icon === ""
            implicitWidth: Config.fontSizeIconLarge * 1.4
            implicitHeight: implicitWidth
            value: stat.value
            strokeWidth: 4
            color: SystemMonitorService.usageColor(stat.value)

            Text {
                anchors.centerIn: parent
                text: Math.round(stat.value) + "%"
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall - 2
                font.bold: true
                color: Config.textColor
            }
        }

        Rectangle {
            visible: stat.icon !== ""
            implicitWidth: Config.fontSizeIconLarge * 1.4
            implicitHeight: implicitWidth
            radius: width / 2
            color: Qt.alpha(Config.accentColor, 0.15)

            Text {
                anchors.centerIn: parent
                text: stat.icon
                font.family: Config.font
                font.pixelSize: Config.fontSizeIconSmall
                color: Config.accentColor
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: stat.label
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                font.bold: true
                color: Config.textColor
            }

            Text {
                Layout.fillWidth: true
                text: stat.detail
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall - 2
                color: Config.subtextColor
                elide: Text.ElideRight
            }
        }
    }
}

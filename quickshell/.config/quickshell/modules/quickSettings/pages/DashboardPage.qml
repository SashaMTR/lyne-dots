pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.config
import qs.services
import "../../quickSettings/"
import "../../../components/"

Item {
    id: root

    signal closeWindow

    // Brightness slider: every monitor (brightness.quickSettings "all"), or
    // one at a time, starting at the one the keys adjust
    readonly property bool allMonitors: Config.brightnessQuickSettings === "all"
    // Picked with the chip until the window closes
    property var pickedMonitor: null
    readonly property var brightnessMonitor: pickedMonitor?.available ? pickedMonitor : BrightnessService.primary

    function nextBrightnessMonitor() {
        const list = BrightnessService.controllable;
        pickedMonitor = list[(list.indexOf(brightnessMonitor) + 1) % list.length] ?? null;
    }

    // md-laptop / md-monitor
    function monitorIcon(monitor: var): string {
        return monitor.internal ? "\u{f0322}" : "\u{f0379}";
    }

    Layout.fillWidth: true
    implicitHeight: main.implicitHeight

    ColumnLayout {
        id: main
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Config.spacing

        ProfileCard {
            Layout.fillWidth: true
            onCloseWindow: root.closeWindow()
        }

        // ========== NOW PLAYING ==========
        Card {
            Layout.fillWidth: true
            visible: MprisService.hasPlayer

            RowLayout {
                Layout.fillWidth: true
                spacing: Config.spacing

                ClippingRectangle {
                    Layout.preferredWidth: Config.fontSizeNormal * 4
                    Layout.preferredHeight: Layout.preferredWidth
                    radius: Config.radius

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
                        text: MprisService.title || I18n.tr("Media")
                        elide: Text.ElideRight
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeNormal
                        font.bold: true
                        color: Config.textColor
                    }

                    Text {
                        Layout.fillWidth: true
                        text: MprisService.artist && MprisService.artist !== "Unknown" ? MprisService.artist : MprisService.album // i18n-ignore
                        elide: Text.ElideRight
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall
                        color: Config.subtextColor
                    }
                }

                ActionButton {
                    icon: "󰒮"
                    enabled: MprisService.canPrevious
                    onClicked: MprisService.previous()
                }

                ActionButton {
                    icon: MprisService.isPlaying ? "󰏤" : "󰐊"
                    baseColor: Config.accentColor
                    hoverColor: Qt.lighter(Config.accentColor, 1.1)
                    textColor: Config.textReverseColor
                    hoverTextColor: Config.textReverseColor
                    enabled: MprisService.canToggle
                    onClicked: MprisService.playPause()
                }

                ActionButton {
                    icon: "󰒭"
                    enabled: MprisService.canNext
                    onClicked: MprisService.next()
                }

                ActionButton {
                    icon: "󰝚"
                    textColor: Config.accentColor
                    hoverTextColor: Config.accentColor
                    onClicked: AmbientService.toggle()
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.max(4, Math.round(Config.padding / 2))

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 3
                    radius: height / 2
                    color: Qt.alpha(Config.textColor, 0.14)

                    Rectangle {
                        width: parent.width * (MprisService.length > 0 ? Math.min(1, MprisService.position / MprisService.length) : 0)
                        height: parent.height
                        radius: parent.radius
                        color: Config.accentColor
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: MprisService.canSeek && MprisService.length > 0
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => MprisService.setPosition((mouse.x / width) * MprisService.length)
                }
            }
        }

        // ========== TOGGLES ==========
        Card {
            Layout.fillWidth: true

            RowLayout {
                Layout.fillWidth: true
                spacing: Config.spacing

                Text {
                    Layout.fillWidth: true
                    text: I18n.tr("Toggles")
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeNormal
                    font.bold: true
                    color: Config.textColor
                }

                Text {
                    visible: QuickSettingsService.editTiles
                    text: I18n.tr("Drag the tiles to reorder")
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                }

                ActionButton {
                    icon: QuickSettingsService.editTiles ? "✓" : "✎"
                    size: Config.fontSizeNormal + Config.padding * 2
                    iconSize: Config.fontSizeNormal
                    textColor: QuickSettingsService.editTiles ? Config.accentColor : Config.subtextColor
                    hoverTextColor: Config.accentColor
                    onClicked: QuickSettingsService.editTiles = !QuickSettingsService.editTiles
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                columnSpacing: Config.spacing
                rowSpacing: Config.spacing

                Repeater {
                    model: QuickSettingsService.tiles

                    Item {
                        id: tileSlot

                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        implicitHeight: tile.implicitHeight
                        z: dragArea.drag.active ? 100 : 0

                        QuickSettingsTile {
                            id: tile

                            width: parent.width
                            height: parent.height
                            icon: tileSlot.modelData.icon
                            label: tileSlot.modelData.label
                            subLabel: tileSlot.modelData.status
                            active: tileSlot.modelData.active
                            hasDetails: tileSlot.modelData.page !== ""
                            onToggled: tileSlot.modelData.toggle()
                            onOpenDetails: QuickSettingsService.showPage(tileSlot.modelData.page)
                        }

                        Rectangle {
                            anchors.fill: parent
                            visible: QuickSettingsService.editTiles
                            radius: Config.radiusLarge
                            color: Qt.alpha(Config.accentColor, 0.12)
                            border.width: 1
                            border.color: Qt.alpha(Config.accentColor, 0.5)
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: QuickSettingsService.editTiles
                            text: "≡"
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeNormal
                            color: Config.accentColor
                        }

                        Rectangle {
                            id: tileGhost

                            width: tileSlot.width
                            height: tileSlot.height
                            radius: Config.radiusLarge
                            color: Config.surface2Color
                            border.width: 1
                            border.color: Config.accentColor
                            opacity: 0.94
                            visible: dragArea.drag.active
                            z: 100

                            Drag.source: tileSlot
                            Drag.mimeData: ({
                                "text/plain": "quick-setting-tile"
                            })
                            Drag.hotSpot: Qt.point(width / 2, height / 2)
                        }

                        MouseArea {
                            id: dragArea

                            anchors.fill: parent
                            enabled: QuickSettingsService.editTiles
                            preventStealing: true
                            cursorShape: dragArea.drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            drag.target: tileGhost
                            drag.axis: Drag.XAndYAxis
                        }

                        DropArea {
                            anchors.fill: parent
                            keys: ["text/plain"]

                            onDropped: drag => {
                                if (drag.source && drag.source.modelData.tileId !== tileSlot.modelData.tileId)
                                    QuickSettingsService.moveTile(drag.source.modelData.tileId, tileSlot.modelData.tileId);
                            }
                        }
                    }
                }
            }
        }

        // ========== SOUND & DISPLAY ==========
        Card {
            Layout.fillWidth: true

            CardHeader {
                icon: "󰓃"
                title: I18n.tr("Output")
                subtitle: AudioService.deviceName(AudioService.sink)

                ActionButton {
                    size: Config.fontSizeNormal + Config.padding * 2
                    icon: "󰅂"
                    iconSize: Config.fontSizeNormal
                    textColor: Config.subtextColor
                    hoverTextColor: Config.accentColor
                    onClicked: QuickSettingsService.showPage("sound")
                }
            }

            QsSlider {
                icon: AudioService.systemIcon
                value: AudioService.volume
                to: AudioService.maxVolume
                stepSize: AudioService.volumeStep
                fillColor: AudioService.muted ? Config.surface3Color : Config.accentColor
                onMoved: val => AudioService.setVolume(val)
                onIconClicked: AudioService.toggleMute()
            }

            QsSlider {
                visible: AudioService.sourceReady
                icon: AudioService.sourceIcon
                value: AudioService.sourceVolume
                fillColor: AudioService.sourceMuted ? Config.surface3Color : Config.accentColor
                onMoved: val => AudioService.setSourceVolume(val)
                onIconClicked: AudioService.toggleSourceMute()
            }

            // Brightness (brightness.quickSettings): the focused monitor with
            // a chip that cycles through the others, or one slider per
            // monitor, named when there's more than one
            Repeater {
                // One fixed row while switching, so it animates instead of being rebuilt
                model: root.allMonitors ? BrightnessService.controllable : root.brightnessMonitor ? 1 : 0

                ColumnLayout {
                    id: monitorBrightness

                    required property var modelData
                    readonly property var monitor: root.allMonitors ? modelData : root.brightnessMonitor

                    Layout.fillWidth: true
                    spacing: Math.round(Config.spacing / 2)

                    RowLayout {
                        visible: root.allMonitors && BrightnessService.controllable.length > 1
                        Layout.fillWidth: true
                        Layout.leftMargin: Math.round(Config.padding / 2)
                        spacing: Config.spacing

                        Text {
                            text: root.monitorIcon(monitorBrightness.monitor)
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall
                            color: Config.subtextColor
                        }

                        Text {
                            Layout.fillWidth: true
                            text: monitorBrightness.monitor.label
                            elide: Text.ElideRight
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall
                            color: Config.subtextColor
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Config.spacing

                        QsSlider {
                            icon: BrightnessService.iconFor(value)
                            value: monitorBrightness.monitor.brightness
                            stepSize: Config.brightnessStep
                            // With the chip, the percentage sits inside it
                            showPercentage: !monitorChip.visible
                            onMoved: val => monitorBrightness.monitor.set(val)
                            onIconClicked: monitorBrightness.monitor.toggle()
                        }

                        // Percentage and next monitor; hovering shows the
                        // current one's name
                        Rectangle {
                            id: monitorChip

                            readonly property bool hovered: chipMouse.containsMouse

                            visible: !root.allMonitors && BrightnessService.controllable.length > 1
                            Layout.preferredHeight: Config.fontSizeIconSmall * 2
                            Layout.preferredWidth: chipRow.implicitWidth + Config.padding * 2
                            radius: Config.radiusLarge
                            color: hovered ? Config.surface2Color : Config.surface1Color

                            Behavior on color {
                                enabled: !Config.themeTransitioning
                                ColorAnimation {
                                    duration: Config.animDurationShort
                                }
                            }

                            RowLayout {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: Math.round(Config.padding / 2)

                                Text {
                                    text: root.monitorIcon(monitorBrightness.monitor)
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeNormal
                                    color: Config.textColor
                                }

                                Text {
                                    Layout.preferredWidth: monitorChip.hovered ? Math.min(implicitWidth, Config.fontSizeSmall * 12) : 0
                                    text: monitorBrightness.monitor.label
                                    // Clipped while it slides open, elided only when too long
                                    elide: nameAnim.running ? Text.ElideNone : Text.ElideRight
                                    clip: true
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeSmall
                                    font.bold: true
                                    color: Config.textColor

                                    Behavior on Layout.preferredWidth {
                                        NumberAnimation {
                                            id: nameAnim
                                            duration: Config.animDurationShort
                                            easing.type: Easing.OutQuad
                                        }
                                    }
                                }

                                Text {
                                    // Fixed width so the chip doesn't jump between values
                                    Layout.preferredWidth: percentMetrics.width
                                    horizontalAlignment: Text.AlignRight
                                    text: Math.round(monitorBrightness.monitor.brightness * 100) + "%"
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeSmall
                                    font.bold: true
                                    color: Config.subtextColor

                                    TextMetrics {
                                        id: percentMetrics
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeSmall
                                        font.bold: true
                                        text: "100%"
                                    }
                                }

                                // md-chevron_right
                                Text {
                                    text: "\u{f0142}"
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeNormal
                                    color: Config.subtextColor
                                }
                            }

                            MouseArea {
                                id: chipMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.nextBrightnessMonitor()
                            }
                        }
                    }
                }
            }
        }
    }
}

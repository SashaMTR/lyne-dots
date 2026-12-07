pragma ComponentBehavior: Bound
import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"
import "../quickSettings/"
import "../systemMonitor/"
import "../calendar/"
import "../dashboard/"
import "../notifications/"

Scope {
    id: root


    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar

            required property var modelData

            property bool enableAutoHide: Config.barAutoHide

            // Blurs only the wallpaper (xray, see hypr appearance.lua), the
            // same as the panels attached to it, so they share one tint
            WlrLayershell.namespace: "qs_attached"

            // Room for the bar's shadow, cast away from the screen edge
            readonly property real shadowRoom: Config.shadowPad

            // The concave corners hang below the reserved area
            implicitHeight: Config.barReservedHeight + Config.barCornerSize + shadowRoom
            color: "transparent"
            screen: modelData
            visible: !AmbientService.visible

            // Auto hide reserves nothing: -1 (what ExclusionMode.Ignore sends).
            // Not 0: the bar starts before state.json is read, reserving its
            // height, and Quickshell never sends a change back to 0 (it
            // compares with a committed state that starts at 0), so the space
            // stayed reserved after login. A single binding: setting
            // exclusiveZone also switches exclusionMode to Normal
            exclusiveZone: Config.barVertical ? 0 : enableAutoHide ? -1 : Config.barReservedHeight

            anchors {
                top: !Config.barOnBottom
                bottom: Config.barOnBottom
                left: true
                right: true
            }

            // Top edge of the bar inside the window: at the bottom of the
            // screen the corners hang above it and the margin goes below
            readonly property int barY: Config.barOnBottom ? Config.barCornerSize + shadowRoom : Config.barMargin
            // Corners touch the side of the bar facing the screen
            readonly property int cornerY: Config.barOnBottom ? 0 : Config.barHeight

            // --- AUTOHIDE ---
            // The content slides out of the window; only a 1px strip at the
            // screen edge keeps taking input to bring it back
            readonly property bool shown: WindowManagerService.anyModuleOpen || !enableAutoHide || mouseSensor.hovered
            // The OSD hangs from the screen edge while the bar is away
            onShownChanged: BarService.setAutoHidden(modelData.name, !shown)
            Component.onCompleted: BarService.setAutoHidden(modelData.name, !shown)
            Component.onDestruction: BarService.setAutoHidden(modelData.name, false)

            HoverHandler {
                id: mouseSensor
            }

            // Only the bar takes input, so the corners hanging under it click
            // through to the windows below
            mask: Region {
                // Vertical rail: the bar stays mapped (popups anchor to it)
                // but takes no space and no input
                y: {
                    if (Config.barVertical || !Config.barOnBottom)
                        return 0;
                    return bar.shown ? Config.barCornerSize + bar.shadowRoom : bar.height - 1;
                }
                width: Config.barVertical ? 0 : bar.width
                height: Config.barVertical ? 0 : (bar.shown ? Config.barReservedHeight : 1)
            }

            Item {
                id: slide

                width: parent.width
                height: parent.height
                opacity: Config.barVertical ? 0 : 1
                y: bar.shown ? 0 : Config.barOnBottom ? height : -height

                Behavior on y {
                    NumberAnimation {
                        duration: Config.animDurationLong
                        easing.type: Easing.OutExpo
                    }
                }

                // A docked bar's shadow follows the bar and its corners; the
                // bar is pushed past the screen edges, so only the side
                // facing the windows shows
                ShapeShadow {
                    id: dockedShadow

                    readonly property real past: Config.shadowPad

                    anchors.fill: parent
                    visible: !Config.barFloating && !Config.barIslands && Config.shadowEnabled && Config.barBackground !== "transparent"

                    Rectangle {
                        x: -dockedShadow.past
                        y: Config.barOnBottom ? bar.barY : -dockedShadow.past
                        width: parent.width + dockedShadow.past * 2
                        height: Config.barHeight + dockedShadow.past
                        color: dockedShadow.shapeColor
                    }

                    ConcaveCorner {
                        x: 0
                        y: bar.cornerY
                        size: Config.barCornerSize
                        flipped: Config.barOnBottom
                        color: dockedShadow.shapeColor
                    }

                    ConcaveCorner {
                        x: parent.width - width
                        y: bar.cornerY
                        size: Config.barCornerSize
                        flipped: Config.barOnBottom
                        color: dockedShadow.shapeColor
                        mirrored: true
                    }
                }

                ConcaveCorner {
                    x: 0
                    y: bar.cornerY
                    size: Config.barCornerSize
                    flipped: Config.barOnBottom
                    color: Config.barBackgroundColor
                }

                ConcaveCorner {
                    x: parent.width - width
                    y: bar.cornerY
                    size: Config.barCornerSize
                    flipped: Config.barOnBottom
                    color: Config.barBackgroundColor
                    mirrored: true
                }

                Item {
                    id: barArea

                    x: Config.barMargin
                    y: bar.barY
                    width: parent.width - Config.barMargin * 2
                    height: Config.barHeight

                    // One background for the whole bar; the "islands" style draws
                    // one per group instead
                    Rectangle {
                        anchors.fill: parent
                        visible: !Config.barIslands
                        radius: Config.barFloating ? Config.radiusLarge : 0
                        color: Config.barBackgroundColor
                        border.width: Config.barBackground === "glass" ? 1 : 0
                        border.color: Config.barGlassBorder

                        PanelShadow {
                            visible: Config.barFloating && Config.shadowEnabled && Config.barBackground !== "transparent"
                            radius: parent.radius
                        }
                    }
                }

                Item {
                    anchors.fill: barArea
                    anchors.leftMargin: Config.spacing
                    anchors.rightMargin: Config.spacing

                    // --- LEFT: launcher, workspaces, active window ---
                    BarIsland {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter

                        LauncherButton {}

                        Workspaces {
                            Layout.leftMargin: Math.round(Config.padding / 2)
                            Layout.rightMargin: Math.round(Config.padding / 2)
                        }

                        BarDivider {
                            visible: activeWindow.visible
                        }

                        ActiveWindow {
                            id: activeWindow
                            Layout.rightMargin: Config.padding
                        }
                    }

                    // --- CENTER: the clock and the optional buttons that
                    // open the dashboard, in the order of its tabs ---
                    BarIsland {
                        id: center
                        anchors.centerIn: parent

                        DynamicIsland {
                            visible: Config.barCenterIsland
                        }

                        CalendarButton {
                            visible: !Config.barCenterIsland
                        }

                        MediaButton {
                            visible: !Config.barCenterIsland
                        }

                        SystemMonitorButton {
                            visible: !Config.barCenterIsland
                        }

                        WeatherButton {
                            visible: !Config.barCenterIsland
                        }
                    }

                    DashboardWindow {
                        screen: bar.modelData
                        anchorItem: center
                    }

                    // --- RIGHT: tray, indicators, quick settings, notifications ---
                    // The widget order is configurable: Settings › Bar › Arrange,
                    // then drag the widgets on the bar.
                    BarRowIsland {
                        id: rightIsland
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        KeyboardLayoutButton {
                            id: layoutButton
                        }

                        BarDivider {
                            visible: layoutButton.visible
                        }

                        Repeater {
                            id: rightRepeater
                            model: Config.barRightOrder

                            Item {
                                id: widgetSlot

                                required property string modelData
                                required property int index

                                readonly property bool shown: {
                                    switch (widgetSlot.modelData) {
                                    case "tray":
                                        return TrayService.hasItems;
                                    case "health":
                                        return MaintenanceService.healthLevel > 0;
                                    case "focus":
                                        return FocusService.active;
                                    case "recorder":
                                        return RecorderService.recording || RecorderService.starting;
                                    case "notifications":
                                        return Config.barShowNotifications;
                                    case "tiling":
                                        return Config.barShowTiling;
                                    default:
                                        return true;
                                    }
                                }
                                readonly property bool dragging: dragArea.drag.active
                                readonly property bool dropTarget: drop.containsDrag

                                // Width synced imperatively: binding it to the
                                // Loader would loop through the layout
                                property real contentWidth: 0
                                function syncWidth(): void {
                                    contentWidth = loader.item ? loader.item.implicitWidth : 0;
                                }

                                visible: shown
                                implicitWidth: contentWidth
                                implicitHeight: Config.barButtonHeight
                                z: dragging ? 100 : 0

                                Component.onCompleted: syncWidth()

                                Loader {
                                    id: loader

                                    anchors.centerIn: parent
                                    opacity: BarEditService.active ? 0.35 : 1
                                    sourceComponent: root.rightWidgets[widgetSlot.modelData] ?? null
                                    onItemChanged: widgetSlot.syncWidth()
                                    onStatusChanged: widgetSlot.syncWidth()
                                }

                                Connections {
                                    target: loader.item

                                    function onImplicitWidthChanged(): void {
                                        widgetSlot.syncWidth();
                                    }
                                }

                                // Tint and drop target in arrange mode
                                Rectangle {
                                    anchors.fill: parent
                                    radius: Config.radius
                                    visible: BarEditService.active
                                    color: widgetSlot.dropTarget ? Qt.alpha(Config.accentColor, 0.28) : Qt.alpha(Config.accentColor, 0.10)
                                    border.width: widgetSlot.dropTarget ? 2 : 1
                                    border.color: widgetSlot.dropTarget ? Config.accentColor : Qt.alpha(Config.textColor, 0.16)
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: BarEditService.active
                                    text: "\u{f0c9}" // md-drag_vertical
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeSmall
                                    color: Config.subtextColor
                                }

                                Rectangle {
                                    id: ghost

                                    width: widgetSlot.width
                                    height: widgetSlot.height
                                    radius: Config.radius
                                    color: Config.surface2Color
                                    border.width: 1
                                    border.color: Config.accentColor
                                    opacity: 0.94
                                    visible: widgetSlot.dragging
                                    z: 100

                                    Drag.source: widgetSlot
                                    Drag.mimeData: ({
                                        "text/plain": "bar-widget"
                                    })
                                    Drag.hotSpot: Qt.point(width / 2, height / 2)
                                }

                                MouseArea {
                                    id: dragArea

                                    anchors.fill: parent
                                    enabled: BarEditService.active
                                    preventStealing: true
                                    cursorShape: dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                    drag.target: ghost
                                    drag.axis: Drag.XAxis
                                    drag.smoothed: true
                                }

                                DropArea {
                                    id: drop

                                    anchors.fill: parent
                                    keys: ["text/plain"]

                                    onDropped: drag => {
                                        if (drag.source && drag.source.index !== widgetSlot.index)
                                            BarEditService.move(drag.source.index, widgetSlot.index);
                                    }
                                }
                            }
                        }

                        BarButton {
                            visible: BarEditService.active
                            contentItem: doneIcon
                            onClicked: BarEditService.active = false

                            Text {
                                id: doneIcon

                                anchors.centerIn: parent
                                text: "\u{f012c}" // md-check
                                font.family: Config.font
                                font.pixelSize: Config.fontSizeNormal
                                color: Config.accentColor
                            }

                            QsToolTip {
                                text: I18n.tr("Done arranging")
                                shown: parent.hovered
                            }
                        }
                    }
                }
            }
        }
    }

    // Right-side widgets that can be reordered in arrange mode
    readonly property var rightWidgets: ({
            tray: trayWidgetComponent,
            health: healthComponent,
            focus: focusComponent,
            recorder: recorderComponent,
            quickSettings: quickSettingsComponent,
            notifications: notificationsComponent,
            tiling: tilingComponent
        })

    Component {
        id: trayWidgetComponent
        TrayWidget {}
    }

    Component {
        id: healthComponent
        HealthBadge {}
    }

    Component {
        id: focusComponent
        FocusIndicator {}
    }

    Component {
        id: recorderComponent
        RecorderIndicator {}
    }

    Component {
        id: quickSettingsComponent
        QuickSettingsButton {}
    }

    Component {
        id: notificationsComponent
        NotificationButton {}
    }

    Component {
        id: tilingComponent
        TilingButton {}
    }
}

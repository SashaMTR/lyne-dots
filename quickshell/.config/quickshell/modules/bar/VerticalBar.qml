pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import "../../components/"

// Optional vertical rail on the left or right edge. It keeps the essentials
// (launcher, clock, workspaces, status and the two popups) and leaves the
// horizontal bar mapped but invisible, so its popups keep their anchors.
Scope {
    id: root

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar

            required property var modelData

            readonly property bool onLeft: Config.barVerticalSide !== "right"
            readonly property int railWidth: Config.barHeight + Config.padding * 2

            screen: modelData
            visible: Config.barVertical && !AmbientService.visible
            anchors {
                top: true
                bottom: true
                left: bar.onLeft
                right: !bar.onLeft
            }
            implicitWidth: railWidth + Config.barMargin * 2
            color: "transparent"
            exclusiveZone: Config.barAutoHide ? -1 : implicitWidth
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "qs_vertical_bar"

            readonly property bool shown: WindowManagerService.anyModuleOpen || !Config.barAutoHide || hover.hovered

            mask: Region {
                x: bar.onLeft ? 0 : bar.width - (bar.shown ? 0 : 2)
                y: 0
                width: bar.shown ? bar.width : 2
                height: bar.height
            }

            HoverHandler {
                id: hover
            }

            Rectangle {
                id: panel

                width: bar.railWidth
                height: bar.height - Config.barMargin * 2
                y: Config.barMargin
                x: bar.onLeft ? (bar.shown ? Config.barMargin : -width) : (bar.shown ? bar.width - width - Config.barMargin : bar.width)
                radius: Config.radiusLarge
                color: Config.barBackgroundColor
                border.width: Config.barBackground === "glass" ? 1 : 0
                border.color: Config.barGlassBorder

                Behavior on x {
                    NumberAnimation {
                        duration: Config.animDurationLong
                        easing.type: Easing.OutExpo
                    }
                }

                PanelShadow {
                    visible: Config.shadowEnabled && Config.barBackground !== "transparent"
                    radius: panel.radius
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Config.padding
                    spacing: Config.padding

                    LauncherButton {
                        Layout.alignment: Qt.AlignHCenter
                        style: "compact"
                        animate: false
                    }

                    BarButton {
                        id: clockButton

                        readonly property string screenName: QsWindow.window?.screen?.name ?? ""

                        Layout.alignment: Qt.AlignHCenter
                        active: DashboardService.screen === screenName
                        contentItem: clockText
                        onClicked: DashboardService.toggle("", screenName)

                        Column {
                            id: clockText

                            spacing: 0

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: TimeService.format("HH")
                                font.family: Config.font
                                font.pixelSize: Config.fontSizeSmall
                                font.bold: true
                                color: clockButton.active ? Config.accentColor : Config.textColor
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: TimeService.format("mm")
                                font.family: Config.font
                                font.pixelSize: Config.fontSizeSmall
                                color: clockButton.active ? Config.accentColor : Config.subtextColor
                            }
                        }
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Config.barButtonHeight - Config.padding * 2
                        Layout.preferredHeight: 1
                        color: Config.surface2Color
                    }

                    VerticalWorkspaces {
                        Layout.alignment: Qt.AlignHCenter
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    HealthBadge {
                        Layout.alignment: Qt.AlignHCenter
                    }

                    BarButton {
                        id: focusButton

                        Layout.alignment: Qt.AlignHCenter
                        visible: FocusService.active
                        active: FocusService.active && !FocusService.paused
                        contentItem: focusIcon
                        onClicked: FocusService.togglePause()
                        onRightClicked: FocusService.stop()

                        Text {
                            id: focusIcon

                            text: FocusService.isBreak ? "󰦖" : "󰔛"
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeNormal
                            color: FocusService.paused ? Config.subtextColor : Config.accentColor
                        }

                        QsToolTip {
                            text: FocusService.formatted
                            shown: focusButton.hovered
                        }
                    }

                    BarButton {
                        Layout.alignment: Qt.AlignHCenter
                        visible: RecorderService.recording || RecorderService.starting
                        active: RecorderService.recording
                        contentItem: recDot
                        onClicked: RecorderService.toggle()
                        onRightClicked: RecorderService.openFolder()

                        Rectangle {
                            id: recDot

                            width: Math.round(Config.padding * 1.6)
                            height: width
                            radius: width / 2
                            color: RecorderService.recording ? Config.errorColor : Config.warningColor

                            SequentialAnimation on opacity {
                                running: RecorderService.recording
                                loops: Animation.Infinite
                                NumberAnimation {
                                    to: 0.3
                                    duration: 700
                                    easing.type: Easing.InOutQuad
                                }
                                NumberAnimation {
                                    to: 1
                                    duration: 700
                                    easing.type: Easing.InOutQuad
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Config.barButtonHeight - Config.padding * 2
                        Layout.preferredHeight: 1
                        color: Config.surface2Color
                    }

                    BarButton {
                        id: qsButton

                        readonly property string screenName: QsWindow.window?.screen?.name ?? ""

                        Layout.alignment: Qt.AlignHCenter
                        active: QuickSettingsService.screen === screenName
                        contentItem: qsIcon
                        onClicked: QuickSettingsService.toggle("", screenName)
                        onRightClicked: NotificationService.toggleDnd()

                        Text {
                            id: qsIcon

                            text: "󰒓"
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeNormal
                            color: qsButton.active ? Config.accentColor : Config.textColor
                        }
                    }

                    BarButton {
                        id: notifButton

                        readonly property string screenName: QsWindow.window?.screen?.name ?? ""

                        Layout.alignment: Qt.AlignHCenter
                        active: NotificationService.historyScreen === screenName
                        contentItem: bell
                        onClicked: NotificationService.toggleHistory(screenName)
                        onRightClicked: NotificationService.toggleDnd()

                        Text {
                            id: bell

                            text: NotificationService.dndEnabled ? "\u{f009b}" : "\u{f009a}"
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeNormal
                            color: notifButton.active ? Config.accentColor : Config.textColor

                            Rectangle {
                                readonly property int textSize: Math.round(Config.fontSizeSmall * 0.7)

                                visible: NotificationService.unseenCount > 0
                                anchors.horizontalCenter: parent.right
                                anchors.verticalCenter: parent.top
                                width: Math.max(height, badgeText.implicitWidth + Config.padding)
                                height: textSize + Math.round(Config.padding * 2 / 3)
                                radius: height / 2
                                color: NotificationService.dndEnabled ? Config.surface2Color : Config.errorColor

                                Text {
                                    id: badgeText
                                    anchors.centerIn: parent
                                    text: NotificationService.unseenCount > 99 ? "99+" : NotificationService.unseenCount
                                    font.family: Config.font
                                    font.pixelSize: parent.textSize
                                    font.bold: true
                                    color: Config.textColor
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

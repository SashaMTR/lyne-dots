pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

// Ryoku-style Game Bar: a small overlay strip on the focused output. It is
// above fullscreen games, never takes keyboard focus, and only covers its
// own panel with input.
PanelWindow {
    id: root

    readonly property var tabs: [
        {
            id: "performance",
            label: I18n.tr("Performance"),
            icon: "󰻠"
        },
        {
            id: "capture",
            label: I18n.tr("Capture"),
            icon: "󰹑"
        },
        {
            id: "media",
            label: I18n.tr("Media"),
            icon: "󰎆"
        },
        {
            id: "audio",
            label: I18n.tr("Audio"),
            icon: "󰕾"
        },
        {
            id: "toggles",
            label: I18n.tr("Toggles"),
            icon: "󰒓"
        },
        {
            id: "resources",
            label: I18n.tr("Resources"),
            icon: "󰍛"
        },
        {
            id: "tasks",
            label: I18n.tr("Tasks"),
            icon: "󰘬"
        },
        {
            id: "gallery",
            label: I18n.tr("Gallery"),
            icon: "󰋩"
        },
        {
            id: "discord",
            label: I18n.tr("Discord"),
            icon: "󰙯"
        }
    ]

    screen: Quickshell.screens.find(s => s.name === GameBarService.screen) ?? Quickshell.screens[0]
    visible: GameBarService.open && GameBarService.enabled
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: surface.y + surface.height
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    mask: Region {
        item: surface
    }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs_gamebar"

    Rectangle {
        id: surface

        y: Config.barReservedHeight + Config.spacing * 2
        width: Math.min(GameBarService.width, Math.max(480, root.width - 32))
        x: Math.max(8, Math.min(root.width - width - 8, Math.round((root.width - width) / 2) + GameBarService.offsetX))
        height: content.implicitHeight + Config.padding * 2
        radius: Config.radiusLarge
        color: Qt.alpha(Config.surface0Color, 0.96)
        border.width: 1
        border.color: Qt.alpha(Config.textColor, 0.14)

        Column {
            id: content

            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: Config.padding
            }
            spacing: Config.spacing

            RowLayout {
                width: content.width
                spacing: Config.padding

                Text {
                    text: I18n.tr("Game Bar")
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeLarge
                    font.bold: true
                    color: Config.textColor
                }

                Text {
                    text: I18n.tr("%1 CPU · %2 RAM", SystemMonitorService.cpuUsage + "%", Math.round(SystemMonitorService.memUsage) + "%")
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                }

                Item {
                    Layout.fillWidth: true
                }

                Item {
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: 28

                    Text {
                        anchors.centerIn: parent
                        text: "⠿"
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeNormal
                        color: Config.subtextColor
                    }

                    MouseArea {
                        id: dragHandle

                        anchors.fill: parent
                        cursorShape: Qt.SizeAllCursor
                        property real startX: 0
                        property real startOffset: 0

                        onPressed: mouse => {
                            dragHandle.startX = mouse.x;
                            dragHandle.startOffset = GameBarService.offsetX;
                        }

                        onPositionChanged: mouse => {
                            if (dragHandle.pressed)
                                GameBarService.setOffsetX(dragHandle.startOffset + mouse.x - dragHandle.startX);
                        }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 28
                    Layout.preferredHeight: 28
                    radius: 14
                    color: closeMouse.containsMouse ? Qt.alpha(Config.errorColor, 0.2) : Config.surface1Color

                    Text {
                        anchors.centerIn: parent
                        text: "✕"
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeNormal
                        font.bold: true
                        color: Config.textColor
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: GameBarService.hide()
                    }
                }
            }

            Flow {
                width: content.width
                spacing: Config.spacing

                Repeater {
                    model: root.tabs

                    Rectangle {
                        id: tab
                        required property var modelData
                        readonly property bool active: GameBarService.card === tab.modelData.id

                        width: tabLabel.implicitWidth + Config.padding * 2
                        height: 30
                        radius: 15
                        color: tab.active ? Qt.alpha(Config.accentColor, 0.18) : "transparent"
                        border.width: tab.active ? 1 : 0
                        border.color: Qt.alpha(Config.accentColor, 0.55)

                        Text {
                            id: tabLabel
                            anchors.centerIn: parent
                            text: tab.modelData.icon + "  " + tab.modelData.label
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall
                            font.bold: tab.active
                            color: tab.active ? Config.accentColor : Config.subtextColor
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: GameBarService.setCard(tab.modelData.id)
                        }
                    }
                }
            }

            Loader {
                id: card

                width: content.width
                height: item ? item.implicitHeight : 0
                sourceComponent: GameBarService.card === "resources" ? resourcesComponent : GameBarService.card === "tasks" ? tasksComponent : GameBarService.card === "capture" ? captureComponent : GameBarService.card === "media" ? mediaComponent : GameBarService.card === "audio" ? audioComponent : GameBarService.card === "toggles" ? togglesComponent : GameBarService.card === "gallery" ? galleryComponent : GameBarService.card === "discord" ? discordComponent : performanceComponent
            }
        }

        Item {
            width: 18
            height: 18
            anchors {
                right: parent.right
                bottom: parent.bottom
            }

            Text {
                anchors.centerIn: parent
                text: "◢"
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall - 1
                color: Config.subtextColor
            }

            MouseArea {
                id: resizeHandle

                anchors.fill: parent
                cursorShape: Qt.SizeFDiagCursor
                property real startX: 0
                property real startWidth: 0

                onPressed: mouse => {
                    resizeHandle.startX = mouse.x;
                    resizeHandle.startWidth = surface.width;
                }

                onPositionChanged: mouse => {
                    if (resizeHandle.pressed)
                        GameBarService.setWidth(resizeHandle.startWidth + mouse.x - resizeHandle.startX);
                }
            }
        }
    }

    Component {
        id: performanceComponent
        PerformanceCard { width: card.width }
    }

    Component {
        id: resourcesComponent
        ResourcesCard { width: card.width }
    }

    Component {
        id: tasksComponent
        TasksCard { width: card.width }
    }

    Component {
        id: galleryComponent
        GalleryCard { width: card.width }
    }

    Component {
        id: discordComponent
        DiscordCard { width: card.width }
    }

    Component {
        id: captureComponent
        CaptureCard { width: card.width }
    }

    Component {
        id: mediaComponent
        MediaCard { width: card.width }
    }

    Component {
        id: audioComponent
        AudioCard { width: card.width }
    }

    Component {
        id: togglesComponent
        TogglesCard { width: card.width }
    }
}

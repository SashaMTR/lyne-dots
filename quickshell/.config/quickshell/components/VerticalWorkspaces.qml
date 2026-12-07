pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.config
import "workspaces"

// Compact workspace column for the vertical bar: one square per workspace of
// this monitor, filled when occupied and accent-colored when active.
Item {
    id: root

    readonly property var parentScreen: QsWindow.window?.screen ?? null
    readonly property int count: Math.min(9, Config.barWorkspaceCount)

    WorkspacesModel {
        id: workspaces
        screen: root.parentScreen
    }

    implicitWidth: Config.barButtonHeight
    implicitHeight: column.implicitHeight

    Column {
        id: column

        width: parent.width
        spacing: Math.round(Config.padding / 2)

        Repeater {
            model: root.count

            Rectangle {
                id: slot

                required property int index

                readonly property int wsId: workspaces.monitorOffset + index + 1
                readonly property bool active: workspaces.relativeActiveId === index + 1
                readonly property bool occupied: workspaces.isOccupied(wsId)
                readonly property bool urgent: workspaces.isUrgent(wsId)

                width: Math.min(Config.barButtonHeight, root.width)
                height: width
                radius: Config.radius
                color: active ? Config.accentColor : occupied ? Config.surface2Color : "transparent"
                border.width: active ? 0 : 1
                border.color: urgent ? Config.errorColor : Qt.alpha(Config.textColor, 0.18)

                Behavior on color {
                    enabled: !Config.themeTransitioning
                    ColorAnimation {
                        duration: Config.animDurationShort
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: slot.index + 1
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    font.bold: slot.active
                    color: slot.active ? Config.textReverseColor : slot.occupied ? Config.textColor : Config.subtextColor
                }

                TapHandler {
                    onTapped: workspaces.focus(slot.wsId)
                }

                HoverHandler {
                    cursorShape: slot.active ? Qt.ArrowCursor : Qt.PointingHandCursor
                }
            }
        }
    }

    WheelHandler {
        property real accumulated: 0

        onWheel: event => {
            accumulated += event.angleDelta.y;
            if (Math.abs(accumulated) < 120)
                return;
            workspaces.step(accumulated > 0 ? -1 : 1);
            accumulated = 0;
        }
    }
}

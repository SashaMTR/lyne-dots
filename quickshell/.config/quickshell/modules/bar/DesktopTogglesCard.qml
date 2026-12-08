pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Desktop quick controls: Wi-Fi, Bluetooth, Do Not Disturb and night light.
Card {
    id: root

    function tile(id: string): var {
        return QuickSettingsService.tiles.find(t => t.tileId === id) ?? null;
    }

    implicitWidth: Config.fontSizeNormal * 23
    color: WidgetTheme.current.background
    border.width: WidgetTheme.current.borderWidth
    border.color: WidgetTheme.current.borderColor
    radius: WidgetTheme.current.radius

    CardHeader {
        icon: "󰒓"
        title: I18n.tr("Quick controls")
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: Config.spacing
        rowSpacing: Config.spacing

        Repeater {
            model: ["wifi", "bluetooth", "dnd", "nightLight"]

            Rectangle {
                id: toggle

                required property string modelData

                readonly property var info: root.tile(toggle.modelData)

                visible: info !== null
                Layout.fillWidth: true
                Layout.preferredHeight: Config.fontSizeIconSmall * 2 + Config.padding * 2
                radius: 18
                color: info && info.active ? Qt.alpha(Config.accentColor, 0.18) : Qt.alpha(Config.surface1Color, 0.55)
                border.width: info && info.active ? 1 : 0
                border.color: Qt.alpha(Config.accentColor, 0.55)

                Behavior on color {
                    enabled: !Config.themeTransitioning
                    ColorAnimation {
                        duration: Config.animDurationShort
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Config.padding * 2
                    anchors.rightMargin: Config.padding * 2
                    spacing: Config.padding + 2

                    Rectangle {
                        implicitWidth: Config.fontSizeIconSmall * 1.5
                        implicitHeight: implicitWidth
                        radius: width / 2
                        color: toggle.info && toggle.info.active ? Config.accentColor : Qt.alpha(Config.textColor, 0.08)

                        Text {
                            anchors.centerIn: parent
                            text: toggle.info ? toggle.info.icon : ""
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall + 1
                            color: toggle.info && toggle.info.active ? Config.textReverseColor : Config.textColor
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text: toggle.info ? toggle.info.label : ""
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall
                            font.bold: true
                            color: Config.textColor
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: toggle.info ? toggle.info.status : ""
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall - 2
                            color: Config.subtextColor
                            elide: Text.ElideRight
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (toggle.info)
                            toggle.info.toggle();
                    }
                }
            }
        }
    }
}

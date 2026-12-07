pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

// Local layout gallery: each preset only changes shell layout/effects.
ColumnLayout {
    id: root

    spacing: Config.spacing * 3

    Repeater {
        model: LayoutPresets.presets

        Card {
            required property var modelData

            Layout.fillWidth: true

            RowLayout {
                Layout.fillWidth: true
                spacing: Config.spacing

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: modelData.name
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeLarge
                        font.bold: true
                        color: Config.textColor
                    }

                    Text {
                        Layout.fillWidth: true
                        text: modelData.description
                        wrapMode: Text.WordWrap
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall
                        color: Config.subtextColor
                    }
                }

                ActionButton {
                    icon: "󰄬"
                    text: I18n.tr("Apply")
                    baseColor: Config.accentColor
                    hoverColor: Qt.lighter(Config.accentColor, 1.1)
                    textColor: Config.textReverseColor
                    onClicked: LayoutPresets.apply(modelData)
                }
            }
        }
    }

    Text {
        Layout.fillWidth: true
        text: I18n.tr("Presets change the bar, launcher, dock, widgets and edge glow. Theme and wallpaper stay untouched.")
        wrapMode: Text.WordWrap
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.subtextColor
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Desktop clock card, digital plus an optional analog face.
Card {
    id: root

    implicitWidth: Config.fontSizeNormal * 23
    color: WidgetTheme.current.background
    border.width: WidgetTheme.current.borderWidth
    border.color: WidgetTheme.current.borderColor
    radius: WidgetTheme.current.radius

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        AnalogClock {
            visible: Config.desktopWidgetAnalog
            Layout.preferredWidth: Config.fontSizeIconLarge * 2.2
            Layout.preferredHeight: Layout.preferredWidth
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: TimeService.format("hh:mm")
                font.family: Config.font
                font.pixelSize: Config.fontSizeIconLarge
                font.bold: true
                color: Config.textColor
            }

            Text {
                Layout.fillWidth: true
                text: TimeService.format(I18n.trc("date format", "dddd dd MMMM"))
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
                elide: Text.ElideRight
            }
        }
    }
}

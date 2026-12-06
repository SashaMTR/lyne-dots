pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Focus timer: running time and phase, only while FocusService is active.
// Click pauses/resumes, right click stops the cycle.
BarButton {
    id: root

    visible: FocusService.active
    active: FocusService.active && !FocusService.paused
    contentItem: content

    onClicked: FocusService.togglePause()
    onRightClicked: FocusService.stop()

    RowLayout {
        id: content
        spacing: Math.round(Config.padding / 2)

        Text {
            text: FocusService.isBreak ? "󰦖" : "󰔛"
            font.family: Config.font
            font.pixelSize: Config.fontSizeNormal
            color: FocusService.paused ? Config.subtextColor : Config.accentColor
        }

        Text {
            text: FocusService.formatted
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            font.bold: true
            color: FocusService.paused ? Config.subtextColor : Config.textColor
        }
    }
}

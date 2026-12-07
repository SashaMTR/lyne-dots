pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.services
import "../../components/"

// Ambient health: only shown when MaintenanceService has something to say
// (failed service, SMART, reboot, old backup, updates, blocked USB). Click
// opens Maintenance, right click refreshes.
BarButton {
    id: root

    readonly property int level: MaintenanceService.healthLevel
    readonly property color stateColor: level >= 2 ? Config.errorColor : Config.warningColor

    visible: level > 0
    active: false
    contentItem: content

    onClicked: SettingsService.open("maintenance")
    onRightClicked: MaintenanceService.refresh()

    Text {
        id: content
        anchors.centerIn: parent
        text: "\u{f0028}" // md-alert_circle
        font.family: Config.font
        font.pixelSize: Config.fontSizeIconSmall
        color: root.stateColor
    }

    QsToolTip {
        text: MaintenanceService.healthText
        shown: root.hovered
    }
}

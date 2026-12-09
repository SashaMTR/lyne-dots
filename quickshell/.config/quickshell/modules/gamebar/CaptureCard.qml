import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import "../../components/"

ColumnLayout {
    id: root

    property string pending: ""

    spacing: Config.spacing

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        ActionButton {
            icon: "󰹑"
            text: I18n.tr("Screenshot")
            onClicked: root.shot()
        }

        ActionButton {
            icon: RecorderService.recording ? "󰻂" : "󰻃"
            text: RecorderService.recording ? I18n.tr("Stop recording") : I18n.tr("Record")
            onClicked: root.record()
        }

        ActionButton {
            icon: "󰉋"
            text: I18n.tr("Folder")
            onClicked: RecorderService.openFolder()
        }
    }

    Text {
        Layout.fillWidth: true
        text: RecorderService.recording ? I18n.tr("Recording · %1", RecorderService.formatted) : RecorderService.starting ? I18n.tr("Selecting…") : I18n.tr("Ready")
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: RecorderService.recording ? Config.errorColor : Config.subtextColor
    }

    Text {
        Layout.fillWidth: true
        visible: RecorderService.lastError !== ""
        text: RecorderService.lastError
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.errorColor
        wrapMode: Text.Wrap
    }

    function shot(): void {
        GameBarService.hide();
        pending = "shot";
        delay.restart();
    }

    function record(): void {
        GameBarService.hide();
        pending = "record";
        delay.restart();
    }

    Timer {
        id: delay

        interval: 160
        onTriggered: {
            if (root.pending === "shot")
                Quickshell.execDetached(["hyprctl", "dispatch", "global", "quickshell:take_screenshot"]);
            else if (root.pending === "record")
                RecorderService.toggle();
            root.pending = "";
        }
    }
}

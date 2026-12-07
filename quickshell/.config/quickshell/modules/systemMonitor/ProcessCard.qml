pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Top CPU processes in Dashboard › System, with a terminate button.
Card {
    id: root

    property bool active: false

    Layout.fillWidth: true

    Component.onCompleted: {
        if (active)
            ProcessService.refresh();
    }
    onActiveChanged: {
        if (active)
            ProcessService.refresh();
    }

    Timer {
        interval: 3000
        running: root.active
        repeat: true
        onTriggered: ProcessService.refresh()
    }

    CardHeader {
        icon: "󰓅"
        title: I18n.tr("Processes")
        subtitle: I18n.tr("Top CPU")

        ActionButton {
            icon: "󰑐"
            size: Config.fontSizeNormal * 2
            iconSize: Config.fontSizeNormal
            textColor: Config.subtextColor
            hoverTextColor: Config.accentColor
            onClicked: ProcessService.refresh()
        }
    }

    Repeater {
        model: ProcessService.processes

        RowLayout {
            required property var modelData

            Layout.fillWidth: true
            spacing: Config.spacing

            Text {
                Layout.preferredWidth: Config.fontSizeNormal * 4.5
                text: modelData.pid
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.mutedColor
            }

            Text {
                Layout.fillWidth: true
                text: modelData.name
                elide: Text.ElideRight
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.textColor
            }

            Text {
                Layout.preferredWidth: Config.fontSizeNormal * 3
                horizontalAlignment: Text.AlignRight
                text: modelData.cpu.toFixed(1) + "%"
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: modelData.cpu > 50 ? Config.errorColor : Config.subtextColor
            }

            ActionButton {
                size: Config.fontSizeNormal * 1.8
                icon: "󰅖"
                textColor: Config.subtextColor
                hoverTextColor: Config.errorColor
                onClicked: ProcessService.terminate(modelData)
            }
        }
    }

    Text {
        Layout.fillWidth: true
        visible: ProcessService.lastError !== ""
        text: ProcessService.lastError
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        color: Config.errorColor
    }
}

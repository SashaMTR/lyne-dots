pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Recording indicator: a red dot and the elapsed time. Click stops the
// recording; right click opens the output folder.
BarButton {
    id: root

    visible: RecorderService.recording || RecorderService.starting
    active: RecorderService.recording
    contentItem: content

    onClicked: RecorderService.toggle()
    onRightClicked: RecorderService.openFolder()

    RowLayout {
        id: content
        spacing: Math.round(Config.padding / 2)

        Rectangle {
            implicitWidth: Math.round(Config.padding * 1.2)
            implicitHeight: implicitWidth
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

        Text {
            text: RecorderService.recording ? "REC " + RecorderService.formatted : I18n.tr("Select…")
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            font.bold: true
            color: RecorderService.recording ? Config.errorColor : Config.warningColor
        }
    }
}

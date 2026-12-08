pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.services
import "../../components/"

// Desktop widget for one installed application. The entry is looked up in
// DesktopEntries at runtime, so apps installed after the shell started show
// up in the picker and existing widgets keep working across updates.
Card {
    id: root

    property string desktopId

    readonly property var entry: DesktopEntries.applications.values.find(e => e.id === root.desktopId) ?? null
    readonly property string title: root.entry ? root.entry.name : root.desktopId
    readonly property string subtitle: root.entry ? (root.entry.comment || root.entry.genericName || I18n.tr("Launch")) : I18n.tr("Not installed")

    implicitWidth: Config.fontSizeNormal * 21
    implicitHeight: Config.fontSizeIconLarge * 2.1 + padding * 2
    color: WidgetTheme.current.background
    border.width: WidgetTheme.current.borderWidth
    border.color: WidgetTheme.current.borderColor
    radius: WidgetTheme.current.radius

    function activate(): void {
        if (root.entry)
            LauncherService.launch(root.entry);
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Config.spacing

        Rectangle {
            Layout.preferredWidth: Config.fontSizeIconLarge * 2.1
            Layout.preferredHeight: Layout.preferredWidth
            radius: Math.min(Config.radiusLarge, WidgetTheme.current.radius)
            color: WidgetTheme.transparent ? "transparent" : Qt.alpha(Config.textColor, 0.08)

            Image {
                anchors.fill: parent
                anchors.margins: Config.padding
                source: IconService.url(root.entry?.icon || "application-x-executable", "application-x-executable")
                sourceSize.width: width * 2
                sourceSize.height: height * 2
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: root.title
                elide: Text.ElideRight
                font.family: Config.font
                font.pixelSize: Config.fontSizeNormal
                font.bold: true
                color: Config.textColor
            }

            Text {
                Layout.fillWidth: true
                text: root.subtitle
                elide: Text.ElideRight
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }
        }

        Text {
            Layout.alignment: Qt.AlignTop
            text: "↗"
            font.family: Config.font
            font.pixelSize: Config.fontSizeNormal
            color: root.entry ? WidgetTheme.current.accent : Config.subtextColor
        }
    }
}

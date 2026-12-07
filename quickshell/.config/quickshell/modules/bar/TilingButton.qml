pragma ComponentBehavior: Bound
import QtQuick
import qs.config
import qs.services
import "../../components/"

// Current Hyprland layout (dwindle / master / scrolling). Click cycles it,
// with the same OSD as the keyboard shortcut.
BarButton {
    id: root

    readonly property var layout: HyprlandSettingsService.tilingLayouts.find(l => l.value === StateService.get("hyprland.general.layout", "dwindle")) ?? HyprlandSettingsService.tilingLayouts[0]
    readonly property string glyph: layout.value === "dwindle" ? "D" : layout.value === "master" ? "M" : "S"

    visible: Config.barShowTiling
    contentItem: label
    onClicked: HyprlandSettingsService.cycleTiling(1)

    Text {
        id: label

        anchors.centerIn: parent
        text: root.glyph
        font.family: Config.font
        font.pixelSize: Config.fontSizeSmall
        font.bold: true
        color: Config.textColor
    }

    QsToolTip {
        text: I18n.tr("Layout: %1", root.layout.label)
        shown: root.hovered
    }
}

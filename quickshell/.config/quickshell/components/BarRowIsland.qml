pragma ComponentBehavior: Bound
import QtQuick
import qs.config

// Group of bar items laid out with a plain Row. Used by the reorderable right
// side: the widgets report their implicit width, and a Row gives each one
// exactly that width without the implicit-size feedback of a RowLayout.
Rectangle {
    id: root

    default property alias content: row.data
    property alias spacing: row.spacing
    readonly property bool framed: Config.barIslands
    readonly property int sidePadding: framed ? Config.padding : 0

    implicitWidth: row.implicitWidth + sidePadding * 2
    implicitHeight: Config.barIslandHeight
    radius: height / 2
    color: framed ? Config.barBackgroundColor : "transparent"
    border.width: framed && Config.barBackground === "glass" ? 1 : 0
    border.color: Config.barGlassBorder

    PanelShadow {
        visible: root.framed && Config.shadowEnabled && Config.barBackground !== "transparent"
        radius: root.radius
    }

    Row {
        id: row

        anchors.left: parent.left
        anchors.leftMargin: root.sidePadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Config.padding
    }
}

pragma ComponentBehavior: Bound
import QtQuick
import qs.config

// Picks the card for a desktop widget key and follows its implicit size.
Item {
    id: root

    property string widgetKey

    implicitWidth: loader.item ? loader.item.implicitWidth : Config.fontSizeNormal * 23
    implicitHeight: loader.item ? loader.item.implicitHeight : Config.fontSizeNormal * 8

    Loader {
        id: loader

        sourceComponent: root.widgetKey === "clock" ? clockComponent : root.widgetKey === "info" ? infoComponent : root.widgetKey === "media" ? mediaComponent : null
    }

    Component {
        id: clockComponent
        DesktopClockCard {}
    }

    Component {
        id: infoComponent
        DesktopInfoCard {}
    }

    Component {
        id: mediaComponent
        DesktopMediaCard {}
    }
}

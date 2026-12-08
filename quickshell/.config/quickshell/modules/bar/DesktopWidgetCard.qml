pragma ComponentBehavior: Bound
import QtQuick
import qs.config

// Picks the card for a desktop widget key and follows its implicit size.
Item {
    id: root

    property string widgetKey
    property real widgetScale: 1

    transform: Scale {
        origin.x: 0
        origin.y: 0
        xScale: root.widgetScale
        yScale: root.widgetScale
    }

    implicitWidth: loader.item ? loader.item.implicitWidth : Config.fontSizeNormal * 23
    implicitHeight: loader.item ? loader.item.implicitHeight : Config.fontSizeNormal * 8

    readonly property var loadedItem: loader.item

    function activate(): void {
        const item = loadedItem;
        if (item && typeof item.activate === "function")
            item.activate();
    }

    Loader {
        id: loader

        sourceComponent: root.widgetKey === "clock" ? clockComponent : root.widgetKey === "info" ? infoComponent : root.widgetKey === "media" ? mediaComponent : root.widgetKey === "system" ? systemComponent : root.widgetKey === "agenda" ? agendaComponent : root.widgetKey === "notes" ? notesComponent : root.widgetKey === "toggles" ? togglesComponent : root.widgetKey.startsWith("app:") ? appComponent : null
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

    Component {
        id: systemComponent
        DesktopSystemCard {}
    }

    Component {
        id: agendaComponent
        DesktopAgendaCard {}
    }

    Component {
        id: notesComponent
        DesktopNotesCard {}
    }

    Component {
        id: togglesComponent
        DesktopTogglesCard {}
    }

    Component {
        id: appComponent
        AppWidgetCard {
            desktopId: root.widgetKey.slice(4)
        }
    }
}

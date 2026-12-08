pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import "../../components/"
import "../settings/pages"

// Top-layer editing pass for the desktop widgets. The normal click-through
// layer hides while this is open, so the cards can be dragged, long-pressed
// for the style picker, and resized from their bottom-right corner.
Scope {
    id: root

    readonly property var widgets: {
        const list = [
            {
                key: "clock",
                on: Config.desktopWidgetClock
            },
            {
                key: "info",
                on: Config.desktopWidgetInfo
            },
            {
                key: "media",
                on: Config.desktopWidgetMedia && MprisService.hasPlayer
            },
            {
                key: "system",
                on: Config.desktopWidgetSystem
            },
            {
                key: "agenda",
                on: Config.desktopWidgetAgenda
            },
            {
                key: "notes",
                on: Config.desktopWidgetNotes
            },
            {
                key: "toggles",
                on: Config.desktopWidgetToggles
            }
        ];
        for (const desktop of DesktopWidgetsService.appWidgets)
            list.push({
                key: DesktopWidgetsService.appKey(desktop),
                on: true
            });
        return list;
    }

    function styleLabel(value): string {
        switch (value) {
        case "material":
            return I18n.tr("Material");
        case "pill":
            return I18n.tr("Pill");
        case "outline":
            return I18n.tr("Outline");
        case "accent":
            return I18n.tr("Accent");
        case "minimal":
            return I18n.tr("Minimal");
        case "sharp":
            return I18n.tr("Sharp");
        case "ios":
            return I18n.tr("iOS");
        case "ios-glass":
            return I18n.tr("iOS Glass");
        case "expressive":
            return I18n.tr("Expressive");
        case "transparent":
            return I18n.tr("Transparent");
        default:
            return I18n.tr("Glass");
        }
    }

    function clockLabel(value): string {
        switch (value) {
        case "hero":
            return I18n.tr("Hero");
        case "ios":
            return I18n.tr("iOS");
        case "android":
            return I18n.tr("Android");
        case "analog":
            return I18n.tr("Analog");
        case "flip":
            return I18n.tr("Flip");
        case "orb":
            return I18n.tr("Orb");
        case "outline":
            return I18n.tr("Outline");
        default:
            return I18n.tr("Compact");
        }
    }

    function builtinLabel(value): string {
        switch (value) {
        case "info":
            return I18n.tr("Weather & tasks");
        case "media":
            return I18n.tr("Now playing");
        case "system":
            return I18n.tr("System");
        case "agenda":
            return I18n.tr("Agenda");
        case "notes":
            return I18n.tr("Notes");
        case "toggles":
            return I18n.tr("Quick controls");
        default:
            return I18n.tr("Clock");
        }
    }

    function builtinEnabled(value): bool {
        switch (value) {
        case "info":
            return Config.desktopWidgetInfo;
        case "media":
            return Config.desktopWidgetMedia;
        case "system":
            return Config.desktopWidgetSystem;
        case "agenda":
            return Config.desktopWidgetAgenda;
        case "notes":
            return Config.desktopWidgetNotes;
        case "toggles":
            return Config.desktopWidgetToggles;
        default:
            return Config.desktopWidgetClock;
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: edit

            required property var modelData

            screen: modelData
            visible: DesktopWidgetsService.edit
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: Qt.rgba(0, 0, 0, 0.42)
            exclusiveZone: -1
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            WlrLayershell.namespace: "qs_desktop_widget_edit"

            readonly property int railSpace: Config.barVertical && Config.barVerticalSide === "left" ? Config.barHeight + Config.barMargin * 2 : 0
            readonly property real originX: railSpace + Config.spacing * 2
            readonly property real originY: (Config.barVertical ? 0 : Config.barReservedHeight) + Config.spacing * 2
            readonly property real availW: Math.max(1, width - originX - Config.spacing * 2)
            readonly property real availH: Math.max(1, height - originY - Config.spacing * 2)

            onVisibleChanged: {
                if (visible)
                    keyCatcher.forceActiveFocus();
            }

            Item {
                id: keyCatcher

                anchors.fill: parent
                focus: true

                Keys.onEscapePressed: {
                    if (widgetAppPicker.visible)
                        widgetAppPicker.close();
                    else if (DesktopWidgetsService.widgetManagerScreen !== "")
                        DesktopWidgetsService.closeWidgetManager();
                    else if (DesktopWidgetsService.stylePickerScreen !== "")
                        DesktopWidgetsService.closeStylePicker();
                    else
                        DesktopWidgetsService.edit = false;
                }
            }

            Repeater {
                model: root.widgets

                Item {
                    id: slot

                    required property var modelData

                    visible: modelData.on
                    readonly property real widgetScale: DesktopWidgetsService.scaleFor(modelData.key)
                    width: card.implicitWidth * widgetScale
                    height: card.implicitHeight * widgetScale
                    z: dragArea.drag.active ? 100 : 0

                    Binding {
                        target: slot
                        property: "x"
                        value: edit.originX + DesktopWidgetsService.positionFor(slot.modelData.key).x * edit.availW
                        when: !dragArea.drag.active
                    }

                    Binding {
                        target: slot
                        property: "y"
                        value: edit.originY + DesktopWidgetsService.positionFor(slot.modelData.key).y * edit.availH
                        when: !dragArea.drag.active
                    }

                    DesktopWidgetCard {
                        id: card
                        width: implicitWidth
                        height: implicitHeight
                        widgetKey: slot.modelData.key
                        widgetScale: slot.widgetScale
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: Config.radiusLarge
                        color: Qt.alpha(Config.accentColor, dragArea.drag.active ? 0.14 : 0.08)
                        border.width: 2
                        border.color: Qt.alpha(Config.accentColor, dragArea.drag.active ? 0.95 : 0.7)
                    }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: Config.padding
                        width: Config.fontSizeIconSmall * 2
                        height: width
                        radius: width / 2
                        color: Config.accentColor

                        Text {
                            anchors.centerIn: parent
                            text: "≡"
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeNormal
                            font.bold: true
                            color: Config.textReverseColor
                        }
                    }

                    MouseArea {
                        id: dragArea

                        anchors.fill: parent
                        enabled: !resizeArea.pressed
                        hoverEnabled: true
                        cursorShape: dragArea.drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        drag.target: slot
                        drag.axis: Drag.XAndYAxis
                        drag.threshold: 6

                        property bool wasDragged: false

                        onPressed: wasDragged = false
                        onPositionChanged: function(mouse) { if (drag.active) wasDragged = true; }
                        onReleased: {
                            if (wasDragged)
                                DesktopWidgetsService.move(slot.modelData.key, (slot.x - edit.originX) / edit.availW, (slot.y - edit.originY) / edit.availH);
                            wasDragged = false;
                        }
                        onPressAndHold: DesktopWidgetsService.openStylePicker(edit.screen.name)
                    }

                    // Bottom-right resize grip. It grows the card around its
                    // top-left corner, so the saved position stays valid.
                    Rectangle {
                        id: resizeHandle

                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: -Math.round(Config.padding / 2)
                        width: Config.fontSizeIconSmall * 1.5
                        height: width
                        radius: Math.round(width / 3)
                        color: Config.accentColor
                        z: 20

                        Text {
                            anchors.centerIn: parent
                            text: "◢"
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall
                            color: Config.textReverseColor
                        }

                        MouseArea {
                            id: resizeArea

                            anchors.fill: parent
                            cursorShape: Qt.SizeFDiagCursor
                            preventStealing: true

                            property real startScale: 1
                            property point startGlobal

                            onPressed: function(mouse) {
                                resizeArea.startScale = DesktopWidgetsService.scaleFor(slot.modelData.key);
                                resizeArea.startGlobal = mapToItem(null, mouse.x, mouse.y);
                            }
                            onPositionChanged: function(mouse) {
                                if (!pressed)
                                    return;
                                const p = mapToItem(null, mouse.x, mouse.y);
                                const delta = ((p.x - resizeArea.startGlobal.x) + (p.y - resizeArea.startGlobal.y)) / 2;
                                DesktopWidgetsService.setScale(slot.modelData.key, resizeArea.startScale + delta / 160);
                            }
                        }
                    }
                }
            }

            Text {
                anchors.top: parent.top
                anchors.topMargin: Config.spacing * 2
                anchors.horizontalCenter: parent.horizontalCenter
                text: I18n.tr("Drag to move · hold for style · corner to resize")
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Qt.rgba(1, 1, 1, 0.75)
            }

            Row {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: Config.spacing * 2
                spacing: Config.spacing

                ActionButton {
                    icon: "Aa"
                    text: I18n.tr("Style")
                    onClicked: DesktopWidgetsService.openStylePicker(edit.screen.name)
                }

                ActionButton {
                    icon: "+"
                    text: I18n.tr("Widgets")
                    onClicked: DesktopWidgetsService.openWidgetManager(edit.screen.name)
                }
            }

            ActionButton {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: Config.spacing * 2
                icon: "✓"
                text: I18n.tr("Done")
                baseColor: Config.accentColor
                hoverColor: Qt.lighter(Config.accentColor, 1.1)
                textColor: Config.textReverseColor
                hoverTextColor: Config.textReverseColor
                onClicked: DesktopWidgetsService.edit = false
            }

            Rectangle {
                id: styleModal

                anchors.fill: parent
                z: 1000
                visible: DesktopWidgetsService.stylePickerScreen === (edit.screen.name)
                color: Qt.rgba(0, 0, 0, 0.58)

                MouseArea {
                    anchors.fill: parent
                    onClicked: DesktopWidgetsService.closeStylePicker()
                }

                Card {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - Config.spacing * 8, Config.fontSizeNormal * 42)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Config.spacing

                        Text {
                            Layout.fillWidth: true
                            text: I18n.tr("Widget style")
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeLarge
                            font.bold: true
                            color: Config.textColor
                        }

                        ActionButton {
                            icon: "+"
                            text: I18n.tr("Widgets")
                            onClicked: DesktopWidgetsService.openWidgetManager(edit.screen.name, DesktopWidgetsService.stylePickerFromDesktop)
                        }

                        ActionButton {
                            icon: "✓"
                            text: I18n.tr("Done")
                            baseColor: Config.accentColor
                            hoverColor: Qt.lighter(Config.accentColor, 1.1)
                            textColor: Config.textReverseColor
                            hoverTextColor: Config.textReverseColor
                            onClicked: DesktopWidgetsService.closeStylePicker()
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: I18n.tr("Applies to every desktop widget. Long-press a widget to reopen this picker.")
                        wrapMode: Text.WordWrap
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall
                        color: Config.subtextColor
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        columnSpacing: Config.spacing
                        rowSpacing: Config.spacing

                        Repeater {
                            model: WidgetTheme.styleIds

                            Rectangle {
                                id: styleTile

                                required property string modelData

                                readonly property var theme: WidgetTheme.data(styleTile.modelData)
                                readonly property bool selected: Config.desktopWidgetStyle === styleTile.modelData

                                Layout.fillWidth: true
                                Layout.preferredHeight: Config.fontSizeNormal * 6
                                radius: Config.radiusLarge
                                color: selected ? Qt.alpha(styleTile.theme.accent, 0.18) : Config.surface1Color
                                border.width: 1
                                border.color: selected ? styleTile.theme.accent : Config.barGlassBorder

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Config.padding

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Config.fontSizeNormal * 3
                                        radius: Math.min(styleTile.theme.radius, 20)
                                        color: styleTile.theme.background
                                        border.width: styleTile.theme.borderWidth
                                        border.color: styleTile.theme.borderColor

                                        Text {
                                            anchors.left: parent.left
                                            anchors.leftMargin: Config.padding
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "12:30"
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall
                                            font.bold: true
                                            color: Config.textColor
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.styleLabel(styleTile.modelData)
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeSmall
                                        color: styleTile.selected ? styleTile.theme.accent : Config.textColor
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: DesktopWidgetsService.style(styleTile.modelData)
                                }
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        Layout.topMargin: Config.spacing
                        visible: Config.desktopWidgetClock
                        text: I18n.tr("Clock shape")
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeNormal
                        font.bold: true
                        color: Config.textColor
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: Config.desktopWidgetClock
                        text: I18n.tr("Only the clock widget. iOS is light and airy; Android is large and stacked.")
                        wrapMode: Text.WordWrap
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall
                        color: Config.subtextColor
                    }

                    GridLayout {
                        Layout.fillWidth: true
                        visible: Config.desktopWidgetClock
                        columns: 3
                        columnSpacing: Config.spacing
                        rowSpacing: Config.spacing

                        Repeater {
                            model: WidgetTheme.clockLayoutIds

                            Rectangle {
                                id: clockTile

                                required property string modelData

                                readonly property bool selected: Config.desktopClockLayout === clockTile.modelData

                                Layout.fillWidth: true
                                Layout.preferredHeight: Config.fontSizeNormal * 6
                                radius: Config.radiusLarge
                                color: selected ? Qt.alpha(WidgetTheme.current.accent, 0.18) : Config.surface1Color
                                border.width: 1
                                border.color: selected ? WidgetTheme.current.accent : Config.barGlassBorder

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Config.padding

                                    ClockLayoutPreview {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Config.fontSizeNormal * 3.6
                                        value: clockTile.modelData
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.clockLabel(clockTile.modelData)
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeSmall
                                        color: clockTile.selected ? WidgetTheme.current.accent : Config.textColor
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: DesktopWidgetsService.clockLayout(clockTile.modelData)
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                id: widgetsModal

                anchors.fill: parent
                z: 1000
                visible: DesktopWidgetsService.widgetManagerScreen === (edit.screen.name)
                color: Qt.rgba(0, 0, 0, 0.58)

                MouseArea {
                    anchors.fill: parent
                    onClicked: DesktopWidgetsService.closeWidgetManager()
                }

                Card {
                    anchors.centerIn: parent
                    width: Math.min(parent.width - Config.spacing * 8, Config.fontSizeNormal * 42)

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Config.spacing

                        Text {
                            Layout.fillWidth: true
                            text: I18n.tr("Widgets")
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeLarge
                            font.bold: true
                            color: Config.textColor
                        }

                        ActionButton {
                            icon: "✓"
                            text: I18n.tr("Done")
                            baseColor: Config.accentColor
                            hoverColor: Qt.lighter(Config.accentColor, 1.1)
                            textColor: Config.textReverseColor
                            hoverTextColor: Config.textReverseColor
                            onClicked: DesktopWidgetsService.closeWidgetManager()
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: I18n.tr("Show, hide or remove the cards on your desktop.")
                        wrapMode: Text.WordWrap
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall
                        color: Config.subtextColor
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Config.spacing

                        Repeater {
                            model: ["clock", "info", "media", "system", "agenda", "notes", "toggles"]

                            Rectangle {
                                id: builtinRow

                                required property string modelData

                                readonly property bool on: root.builtinEnabled(builtinRow.modelData)

                                Layout.fillWidth: true
                                Layout.preferredHeight: Config.fontSizeNormal * 2.8
                                radius: Config.radius
                                color: builtinMouse.containsMouse ? Config.surface1Color : "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Config.padding * 2
                                    anchors.rightMargin: Config.padding * 2
                                    spacing: Config.spacing

                                    Text {
                                        Layout.fillWidth: true
                                        text: root.builtinLabel(builtinRow.modelData)
                                        font.family: Config.font
                                        font.pixelSize: Config.fontSizeNormal
                                        color: builtinRow.on ? Config.textColor : Config.subtextColor
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: Config.fontSizeNormal * 2.2
                                        Layout.preferredHeight: Config.fontSizeNormal * 1.2
                                        radius: height / 2
                                        color: builtinRow.on ? Config.accentColor : Config.surface2Color

                                        Rectangle {
                                            width: parent.height - 4
                                            height: width
                                            radius: width / 2
                                            y: 2
                                            x: builtinRow.on ? parent.width - width - 2 : 2
                                            color: Config.textReverseColor

                                            Behavior on x {
                                                NumberAnimation {
                                                    duration: Config.animDurationShort
                                                }
                                            }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: builtinMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: DesktopWidgetsService.setBuiltinWidget(builtinRow.modelData, !builtinRow.on)
                                }
                            }
                        }

                        Repeater {
                            model: DesktopWidgetsService.appWidgets

                            Rectangle {
                                id: managerAppRow

                                required property string modelData

                                readonly property var entry: DesktopEntries.applications.values.find(e => e.id === managerAppRow.modelData) ?? null

                                Layout.fillWidth: true
                                Layout.preferredHeight: Config.fontSizeNormal * 2.8
                                radius: Config.radius
                                color: "transparent"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Config.padding * 2
                                    anchors.rightMargin: Config.padding * 2
                                    spacing: Config.spacing

                                    Rectangle {
                                        Layout.preferredWidth: Config.fontSizeIconSmall * 1.8
                                        Layout.preferredHeight: Layout.preferredWidth
                                        radius: Math.min(Config.radius, height / 2)
                                        color: Qt.alpha(Config.textColor, 0.08)

                                        Image {
                                            anchors.fill: parent
                                            anchors.margins: Config.padding / 2
                                            source: IconService.url(managerAppRow.entry?.icon || "application-x-executable", "application-x-executable")
                                            sourceSize: Qt.size(width * 2, height * 2)
                                            fillMode: Image.PreserveAspectFit
                                            asynchronous: true
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            Layout.fillWidth: true
                                            text: managerAppRow.entry ? managerAppRow.entry.name : managerAppRow.modelData
                                            elide: Text.ElideRight
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeNormal
                                            color: Config.textColor
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: managerAppRow.entry ? (managerAppRow.entry.comment || managerAppRow.entry.genericName || I18n.tr("Launch")) : I18n.tr("Not installed")
                                            elide: Text.ElideRight
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall
                                            color: Config.subtextColor
                                        }
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: Config.fontSizeIconSmall * 2
                                        Layout.preferredHeight: Layout.preferredWidth
                                        radius: width / 2
                                        color: appRowMouse.containsMouse && appRowMouse.mouseX > appRowMouse.width - Config.fontSizeNormal * 3 ? Qt.alpha(Config.errorColor, 0.24) : Qt.alpha(Config.errorColor, 0.14)

                                        Text {
                                            anchors.centerIn: parent
                                            text: "✕"
                                            font.family: Config.font
                                            font.pixelSize: Config.fontSizeSmall
                                            font.bold: true
                                            color: Config.errorColor
                                        }
                                    }
                                }

                                MouseArea {
                                    id: appRowMouse

                                    x: 0
                                    y: 0
                                    width: parent.width
                                    height: parent.height
                                    z: 10
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: function(mouse) {
                                        if (mouse.x > width - Config.fontSizeNormal * 3)
                                            DesktopWidgetsService.removeAppWidget(managerAppRow.modelData);
                                    }
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Config.fontSizeNormal * 2.8
                            radius: Config.radius
                            color: addAppMouse.containsMouse ? Config.surface1Color : "transparent"

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Config.padding * 2
                                anchors.rightMargin: Config.padding * 2
                                spacing: Config.spacing

                                Text {
                                    Layout.fillWidth: true
                                    text: I18n.tr("Add an app widget")
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeNormal
                                    color: Config.textColor
                                }

                                Text {
                                    text: "+"
                                    font.family: Config.font
                                    font.pixelSize: Config.fontSizeLarge
                                    font.bold: true
                                    color: Config.accentColor
                                }
                            }

                            MouseArea {
                                id: addAppMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: widgetAppPicker.openWith("")
                            }
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: DesktopWidgetsService.appWidgets.length === 0
                            text: I18n.tr("No app widgets yet.")
                            wrapMode: Text.WordWrap
                            font.family: Config.font
                            font.pixelSize: Config.fontSizeSmall
                            color: Config.subtextColor
                        }
                    }
                }
            }

            AppPicker {
                id: widgetAppPicker
                title: I18n.tr("Add an app widget")
                onPicked: entry => DesktopWidgetsService.addAppWidget(entry.id)
            }
        }
    }
}


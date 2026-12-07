pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config

// Visual themes for the desktop widgets: fill, border and corner radius.
// The same data drives the Settings gallery previews.
Singleton {
    id: root

    readonly property var current: root.data(Config.desktopWidgetStyle)

    function data(value): var {
        switch (value) {
        case "material":
            return {
                background: Config.surface1Color,
                borderWidth: 0,
                borderColor: "transparent",
                radius: Math.round(Config.radiusLarge * 1.7)
            };
        case "pill":
            return {
                background: Qt.alpha(Config.surface0Color, 0.55),
                borderWidth: 1,
                borderColor: Config.barGlassBorder,
                radius: Math.round(Config.fontSizeIconLarge * 1.5)
            };
        case "outline":
            return {
                background: "transparent",
                borderWidth: 1,
                borderColor: Qt.alpha(Config.textColor, 0.35),
                radius: Config.radius
            };
        case "accent":
            return {
                background: Qt.alpha(Config.accentColor, 0.16),
                borderWidth: 1,
                borderColor: Qt.alpha(Config.accentColor, 0.5),
                radius: Math.round(Config.radiusLarge * 1.3)
            };
        case "minimal":
            return {
                background: Qt.alpha(Config.surface0Color, 0.18),
                borderWidth: 0,
                borderColor: "transparent",
                radius: Config.radius
            };
        case "sharp":
            return {
                background: Config.surface1Color,
                borderWidth: 0,
                borderColor: "transparent",
                radius: 0
            };
        default:
            return {
                background: Qt.alpha(Config.surface0Color, 0.55),
                borderWidth: 1,
                borderColor: Config.barGlassBorder,
                radius: Config.radiusLarge
            };
        }
    }
}

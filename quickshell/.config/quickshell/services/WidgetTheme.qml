pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config

// Visual themes for the desktop widgets: fill, border, corner radius and
// accent. The same data drives the Settings gallery previews and the
// long-press style picker on the desktop.
Singleton {
    id: root

    readonly property var styleIds: ["glass", "material", "pill", "outline", "accent", "minimal", "transparent", "sharp", "ios", "ios-glass", "expressive"]
    readonly property var clockLayoutIds: ["compact", "hero", "ios", "android", "analog", "flip", "orb", "outline"]
    readonly property var current: root.data(Config.desktopWidgetStyle)
    // Card fill and border are both invisible in this style.
    readonly property bool transparent: Config.desktopWidgetStyle === "transparent"

    function data(value): var {
        switch (value) {
        case "material":
            return {
                background: Config.surface1Color,
                borderWidth: 0,
                borderColor: "transparent",
                radius: Math.round(Config.radiusLarge * 1.7),
                accent: Config.accentColor
            };
        case "pill":
            return {
                background: Qt.alpha(Config.surface0Color, 0.55),
                borderWidth: 1,
                borderColor: Config.barGlassBorder,
                radius: Math.round(Config.fontSizeIconLarge * 1.5),
                accent: Config.accentColor
            };
        case "outline":
            return {
                background: "transparent",
                borderWidth: 1,
                borderColor: Qt.alpha(Config.textColor, 0.35),
                radius: Config.radius,
                accent: Config.accentColor
            };
        case "accent":
            return {
                background: Qt.alpha(Config.accentColor, 0.16),
                borderWidth: 1,
                borderColor: Qt.alpha(Config.accentColor, 0.5),
                radius: Math.round(Config.radiusLarge * 1.3),
                accent: Config.accentColor
            };
        case "minimal":
            return {
                background: Qt.alpha(Config.surface0Color, 0.18),
                borderWidth: 0,
                borderColor: "transparent",
                radius: Config.radius,
                accent: Config.accentColor
            };
        case "transparent":
            return {
                background: "transparent",
                borderWidth: 0,
                borderColor: "transparent",
                radius: 0,
                accent: Config.accentColor
            };
        case "sharp":
            return {
                background: Config.surface1Color,
                borderWidth: 0,
                borderColor: "transparent",
                radius: 0,
                accent: Config.accentColor
            };
        case "ios":
            // Dark frosted iOS widget: very round, no outline, system blue.
            return {
                background: Qt.alpha("#1c1c1e", 0.92),
                borderWidth: 0,
                borderColor: "transparent",
                radius: 30,
                accent: "#0a84ff"
            };
        case "ios-glass":
            // The lighter frosted variant, with a thin white rim.
            return {
                background: Qt.alpha("#2c2c2e", 0.64),
                borderWidth: 1,
                borderColor: Qt.alpha("#ffffff", 0.16),
                radius: 30,
                accent: "#5e5ce6"
            };
        case "expressive":
            // Material 3 Expressive: tonal surface, a visible accent rim and
            // the largest radius of the set.
            return {
                background: Qt.alpha(Config.surface1Color, 0.82),
                borderWidth: 1,
                borderColor: Qt.alpha(Config.accentColor, 0.28),
                radius: Math.round(Config.fontSizeIconLarge * 1.15),
                accent: Config.accentColor
            };
        default:
            return {
                background: Qt.alpha(Config.surface0Color, 0.55),
                borderWidth: 1,
                borderColor: Config.barGlassBorder,
                radius: Config.radiusLarge,
                accent: Config.accentColor
            };
        }
    }
}

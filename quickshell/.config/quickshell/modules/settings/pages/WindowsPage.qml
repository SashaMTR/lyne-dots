pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"

ColumnLayout {
    id: root

    readonly property bool blurEnabled: StateService.get("hyprland.decoration.blur.enabled", true)
    readonly property bool shadowEnabled: StateService.get("hyprland.decoration.shadow.enabled", true)
    readonly property bool dimInactive: StateService.get("hyprland.decoration.dim_inactive", false)
    readonly property bool scrolling: StateService.get("hyprland.general.layout", "dwindle") === "scrolling"

    spacing: Config.spacing * 3

    HyprlandErrorGroup {}

    SettingsGroup {
        title: I18n.tr("Gaps & borders")

        SliderRow {
            label: I18n.tr("Inner gaps")
            description: I18n.tr("Space between windows")
            path: "hyprland.general.gaps_in"
            from: 0
            to: 20
            format: v => v + "px"
        }

        SliderRow {
            label: I18n.tr("Outer gaps")
            description: I18n.tr("Space between windows and the screen edges")
            path: "hyprland.general.gaps_out"
            from: 0
            to: 40
            format: v => v + "px"
        }

        SliderRow {
            label: I18n.tr("Border size")
            description: I18n.tr("Colors come from the current theme")
            path: "hyprland.general.border_size"
            from: 0
            to: 6
            format: v => v + "px"
        }

        SliderRow {
            label: I18n.tr("Corner radius")
            description: I18n.tr("Window corners; the shell has its own in Appearance › Layout")
            path: "hyprland.decoration.rounding"
            from: 0
            to: 20
            format: v => v + "px"
        }

        SliderRow {
            label: I18n.tr("Corner curve")
            description: I18n.tr("Squircle amount: low is round, high is closer to a square")
            path: "hyprland.decoration.rounding_power"
            from: 1
            to: 10
            stepSize: 0.1
            format: v => Number(v).toFixed(1)
        }

        ToggleRow {
            label: I18n.tr("Resize on border")
            description: I18n.tr("Drag the edge or corner of a window to resize it")
            path: "hyprland.general.resize_on_border"
        }

        ToggleRow {
            label: I18n.tr("Allow tearing")
            description: I18n.tr("Lower latency in games, at the cost of possible screen tearing")
            path: "hyprland.general.allow_tearing"
        }
    }

    SettingsGroup {
        title: I18n.tr("Tiling")

        // Label repeated here for the Settings search (it reads the page source)
        TilingPicker {
            label: I18n.tr("Layout")
            showCycleKeys: true
        }

        SliderRow {
            enabled: root.scrolling
            label: I18n.tr("Column width")
            description: I18n.tr("Width of new columns in the Scrolling layout; Super + Tab cycles the focused one")
            path: "hyprland.scrolling.column_width"
            from: 0.3
            to: 1
            stepSize: 0.05
            format: v => Math.round(v * 100) + "%"
        }

        SelectRow {
            enabled: root.scrolling
            label: I18n.tr("Focused column")
            description: I18n.tr("Fit just scrolls it into view; Center puts it in the middle of the screen")
            path: "hyprland.scrolling.focus_fit_method"
            options: [
                {
                    label: I18n.tr("Fit"),
                    value: 1
                },
                {
                    label: I18n.tr("Center"),
                    value: 0
                }
            ]
        }

        ToggleRow {
            enabled: root.scrolling
            label: I18n.tr("Lone column fills the screen")
            description: I18n.tr("A single column takes the whole width of the workspace")
            path: "hyprland.scrolling.fullscreen_on_one_column"
        }

        SelectRow {
            enabled: root.scrolling
            label: I18n.tr("Direction")
            description: I18n.tr("Where new columns appear and the strip scrolls")
            path: "hyprland.scrolling.direction"
            options: [
                {
                    label: I18n.tr("Right"),
                    value: "right"
                },
                {
                    label: I18n.tr("Left"),
                    value: "left"
                },
                {
                    label: I18n.tr("Down"),
                    value: "down"
                },
                {
                    label: I18n.tr("Up"),
                    value: "up"
                }
            ]
        }

        ToggleRow {
            label: I18n.tr("Dwindle: preserve split")
            description: I18n.tr("Keep the direction of a split when a window is closed and another opened")
            path: "hyprland.dwindle.preserve_split"
        }

        ToggleRow {
            label: I18n.tr("Dwindle: smart split")
            description: I18n.tr("Choose the split direction from the pointer position")
            path: "hyprland.dwindle.smart_split"
        }

        SliderRow {
            label: I18n.tr("Master: ratio")
            description: I18n.tr("How much of the screen the master column takes")
            path: "hyprland.master.mfact"
            from: 0.1
            to: 0.9
            stepSize: 0.05
            format: v => Math.round(v * 100) + "%"
        }

        SelectRow {
            label: I18n.tr("Master: new windows")
            description: I18n.tr("Whether new windows become the master, a slave, or inherit the last one")
            path: "hyprland.master.new_status"
            options: [
                {
                    label: I18n.tr("Master"),
                    value: "master"
                },
                {
                    label: I18n.tr("Slave"),
                    value: "slave"
                },
                {
                    label: I18n.tr("Inherit"),
                    value: "inherit"
                }
            ]
        }
    }

    SettingsGroup {
        title: I18n.tr("Decoration")

        SliderRow {
            label: I18n.tr("Active window opacity")
            description: I18n.tr("Opacity of the focused window")
            path: "hyprland.decoration.active_opacity"
            from: 0.5
            to: 1
            stepSize: 0.05
            format: v => Math.round(v * 100) + "%"
        }

        SliderRow {
            label: I18n.tr("Inactive window opacity")
            description: I18n.tr("Fade windows that don't have focus")
            path: "hyprland.decoration.inactive_opacity"
            from: 0.5
            to: 1
            stepSize: 0.05
            format: v => Math.round(v * 100) + "%"
        }

        SliderRow {
            label: I18n.tr("Fullscreen opacity")
            description: I18n.tr("Opacity of a fullscreen window")
            path: "hyprland.decoration.fullscreen_opacity"
            from: 0.5
            to: 1
            stepSize: 0.05
            format: v => Math.round(v * 100) + "%"
        }

        ToggleRow {
            label: I18n.tr("Dim inactive windows")
            description: I18n.tr("Darken windows without focus")
            path: "hyprland.decoration.dim_inactive"
        }

        SliderRow {
            enabled: root.dimInactive
            label: I18n.tr("Dim strength")
            description: I18n.tr("How dark an unfocused window becomes")
            path: "hyprland.decoration.dim_strength"
            from: 0
            to: 1
            stepSize: 0.05
            format: v => Math.round(v * 100) + "%"
        }

        ToggleRow {
            label: I18n.tr("Animations")
            description: I18n.tr("Window, workspace and layer animations")
            path: "hyprland.animations.enabled"
        }
    }

    SettingsGroup {
        title: I18n.tr("Blur")

        ToggleRow {
            label: I18n.tr("Blur")
            description: I18n.tr("Blur what's behind transparent windows and the shell")
            path: "hyprland.decoration.blur.enabled"
        }

        SliderRow {
            enabled: root.blurEnabled
            label: I18n.tr("Blur size")
            path: "hyprland.decoration.blur.size"
            from: 1
            to: 16
        }

        StepperRow {
            enabled: root.blurEnabled
            label: I18n.tr("Blur passes")
            description: I18n.tr("More passes look smoother but cost more GPU")
            path: "hyprland.decoration.blur.passes"
            from: 1
            to: 4
        }

        SliderRow {
            enabled: root.blurEnabled
            label: I18n.tr("Blur noise")
            description: I18n.tr("Grain in the blur; 0 is clean, higher hides banding")
            path: "hyprland.decoration.blur.noise"
            from: 0
            to: 0.2
            stepSize: 0.01
            format: v => Number(v).toFixed(2)
        }

        SliderRow {
            enabled: root.blurEnabled
            label: I18n.tr("Blur brightness")
            description: I18n.tr("Lighten or darken what is behind the window")
            path: "hyprland.decoration.blur.brightness"
            from: 0.5
            to: 1.5
            stepSize: 0.01
            format: v => Number(v).toFixed(2)
        }

        SliderRow {
            enabled: root.blurEnabled
            label: I18n.tr("Blur contrast")
            description: I18n.tr("Contrast of the blurred colours")
            path: "hyprland.decoration.blur.contrast"
            from: 0.5
            to: 1.5
            stepSize: 0.01
            format: v => Number(v).toFixed(2)
        }

        SliderRow {
            enabled: root.blurEnabled
            label: I18n.tr("Blur vibrancy")
            description: I18n.tr("Saturation of the blurred colours")
            path: "hyprland.decoration.blur.vibrancy"
            from: 0
            to: 1
            stepSize: 0.01
            format: v => Number(v).toFixed(2)
        }

        ToggleRow {
            enabled: root.blurEnabled
            label: I18n.tr("Blur popups")
            description: I18n.tr("Menus and tooltips get the same blur")
            path: "hyprland.decoration.blur.popups"
        }

        ToggleRow {
            enabled: root.blurEnabled
            label: I18n.tr("Xray blur")
            description: I18n.tr("Blur the wallpaper only, so every panel shares one tint")
            path: "hyprland.decoration.blur.xray"
        }
    }

    SettingsGroup {
        title: I18n.tr("Shadows")

        ToggleRow {
            label: I18n.tr("Shadows")
            description: I18n.tr("Drop shadows under windows")
            path: "hyprland.decoration.shadow.enabled"
        }

        SliderRow {
            enabled: root.shadowEnabled
            label: I18n.tr("Shadow range")
            description: I18n.tr("How far the shadow spreads")
            path: "hyprland.decoration.shadow.range"
            from: 0
            to: 50
            format: v => v + "px"
        }

        SliderRow {
            enabled: root.shadowEnabled
            label: I18n.tr("Shadow power")
            description: I18n.tr("How quickly the shadow fades")
            path: "hyprland.decoration.shadow.render_power"
            from: 1
            to: 4
        }

        ToggleRow {
            enabled: root.shadowEnabled
            label: I18n.tr("Sharp shadow")
            description: I18n.tr("A crisper edge instead of a soft gradient")
            path: "hyprland.decoration.shadow.sharp"
        }
    }

    SettingsGroup {
        title: I18n.tr("Behavior")

        ToggleRow {
            label: I18n.tr("Focus on activate")
            description: I18n.tr("A window that asks for attention takes focus")
            path: "hyprland.misc.focus_on_activate"
        }

        ToggleRow {
            label: I18n.tr("Middle-click paste")
            description: I18n.tr("Paste the primary selection with the middle mouse button")
            path: "hyprland.misc.middle_click_paste"
        }

        ToggleRow {
            label: I18n.tr("Window swallowing")
            description: I18n.tr("Hide a terminal while a window it launched is open")
            path: "hyprland.misc.enable_swallow"
        }
    }

    SettingsGroup {
        title: I18n.tr("Cursor")

        ToggleRow {
            label: I18n.tr("Hide while typing")
            description: I18n.tr("Hide the pointer when a key is pressed")
            path: "hyprland.cursor.hide_on_key_press"
        }

        SliderRow {
            label: I18n.tr("Hide idle cursor after")
            description: I18n.tr("0 keeps the pointer visible")
            path: "hyprland.cursor.inactive_timeout"
            from: 0
            to: 30
            format: v => v === 0 ? I18n.tr("Off") : v + " s"
        }

        ToggleRow {
            label: I18n.tr("No cursor warps")
            description: I18n.tr("Don't move the pointer to a newly focused window")
            path: "hyprland.cursor.no_warps"
        }
    }

}

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../rows/"
import "../../../components/"

// Which tiles the Quick Settings panel shows. The order is edited by
// dragging them in the panel itself.
ColumnLayout {
    id: root

    spacing: Config.spacing * 3

    SettingsGroup {
        title: I18n.tr("Quick Settings tiles")

        Repeater {
            model: QuickSettingsService.allTiles

            ToggleRow {
                id: tile
                required property var modelData

                label: modelData.label
                description: modelData.available ? I18n.tr("Show %1 in the panel", modelData.label) : I18n.tr("Unavailable right now")
                enabled: modelData.available
                checked: Array.from(QuickSettingsService.hidden).indexOf(modelData.tileId) < 0
                onToggled: value => QuickSettingsService.setHidden(modelData.tileId, !value)
            }
        }
    }

    SettingsGroup {
        title: I18n.tr("Order")

        SettingRow {
            label: I18n.tr("Reset")
            description: I18n.tr("Show every tile again; drag them in the panel to reorder")

            ActionButton {
                icon: "󰑐"
                text: I18n.tr("Show all")
                onClicked: QuickSettingsService.showAllTiles()
            }
        }
    }
}

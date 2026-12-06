pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import "../../components/"

// Cover-flow row for the wallpaper picker: the selected card in the middle,
// the others stepping away, shrinking and rotating around Y. Simple positions
// (index - pos) keep the selected card exactly centered.
Item {
    id: root

    property var model: []
    property int currentIndex: 0
    property int tileWidth: Config.fontSizeNormal * 18
    readonly property int tileHeight: Math.round(tileWidth * 9 / 16)
    property real sideScale: 0.72
    // Degrees per one-card step; the angle saturates at 2.5 steps
    property real sideRotation: 6

    signal selectRequested(int index)
    signal activated
    signal menuRequested(Item anchor, string path)

    readonly property int count: model.length
    readonly property real gap: Config.spacing * 2
    // Side cards tuck behind the selected one, as in the reference
    readonly property real step: tileWidth * 0.72
    readonly property real reach: width / 2 / step + 2.5

    property real pos: currentIndex
    Behavior on pos {
        NumberAnimation {
            duration: Config.animDuration
            easing.type: Easing.OutCubic
        }
    }

    implicitHeight: tileHeight

    onCurrentIndexChanged: pos = currentIndex
    onModelChanged: pos = Math.max(0, Math.min(count - 1, currentIndex))
    Component.onCompleted: pos = Math.max(0, Math.min(count - 1, currentIndex))

    Repeater {
        model: root.model

        Item {
            id: card

            required property int index
            required property string modelData

            readonly property real d: index - root.pos
            readonly property real ad: Math.abs(d)

            visible: ad < root.reach
            width: root.tileWidth
            height: root.tileHeight
            x: Math.round((root.width - width) / 2 + d * root.step)
            y: Math.round((root.height - height) / 2)
            z: 100 - ad * 10
            scale: 1 - (1 - root.sideScale) * Math.min(ad, 1)
            opacity: 1 - 0.45 * Math.min(ad, 1)

            transform: Rotation {
                origin.x: card.width / 2
                origin.y: card.height / 2
                axis { x: 0; y: 1; z: 0 }
                angle: -Math.max(-2.5, Math.min(2.5, card.d)) * root.sideRotation
            }

            WallpaperTile {
                anchors.fill: parent
                path: card.modelData
                current: card.modelData === WallpaperService.currentWallpaper
                highlighted: card.index === root.currentIndex
                highlightColor: Qt.alpha(Config.textColor, 0.5)
                showCurrentBadge: false
                showName: false
                onActivated: card.index === root.currentIndex ? root.activated() : root.selectRequested(card.index)
                onMenuRequested: anchor => root.menuRequested(anchor, card.modelData)
            }
        }
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const delta = event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x;
            root.selectRequested(root.currentIndex + (delta < 0 ? 1 : -1));
        }
    }
}

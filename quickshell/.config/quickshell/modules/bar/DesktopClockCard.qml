pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services
import "../../components/"

// Desktop clock card. The layout can be a compact row, a big hero time, a
// large analog face, a flip clock or a circular orb; the time format and
// date are configurable.
Card {
    id: root

    readonly property string layout: Config.desktopClockLayout
    readonly property bool orb: layout === "orb"
    readonly property bool hero: layout === "hero"
    readonly property bool analog: layout === "analog"
    readonly property bool flip: layout === "flip"
    readonly property bool ios: layout === "ios"
    readonly property bool android: layout === "android"
    readonly property bool outline: layout === "outline"
    readonly property bool use12: Config.desktopClockFormat.startsWith("12")
    readonly property bool showSeconds: Config.desktopClockFormat.endsWith("seconds")
    readonly property string timeFormat: (use12 ? "h:mm" : "HH:mm") + (showSeconds ? ":ss" : "") + (use12 ? " AP" : "")
    readonly property string dateFormat: Config.desktopClockDateFormat === "long" ? I18n.trc("date format", "dddd dd MMMM") : Config.desktopClockDateFormat === "short" ? I18n.trc("date format", "ddd, dd MMM") : ""
    readonly property string dateText: dateFormat !== "" ? root.now.toLocaleString(I18n.locale, dateFormat) : ""
    readonly property string timeText: root.now.toLocaleString(I18n.locale, timeFormat)
    readonly property string hoursText: {
        const hour = use12 ? (root.now.getHours() % 12 || 12) : root.now.getHours();
        return String(hour).padStart(2, "0");
    }
    readonly property string minutesText: String(root.now.getMinutes()).padStart(2, "0")
    readonly property string secondsText: String(root.now.getSeconds()).padStart(2, "0")
    readonly property string suffixText: use12 ? (root.now.getHours() >= 12 ? "PM" : "AM") : ""
    readonly property var flipParts: {
        const parts = [
            {
                text: root.hoursText
            },
            {
                text: ":"
            },
            {
                text: root.minutesText
            }
        ];
        if (root.showSeconds)
            parts.push({
                text: ":"
            }, {
                text: root.secondsText
            });
        if (root.suffixText !== "")
            parts.push({
                text: root.suffixText
            });
        return parts;
    }

    property date now: new Date()

    // Sizes are synced imperatively: the Card base's implicit size binding
    // won over the derived one when the layout changed at runtime.
    function syncSize(): void {
        // Read the string, not the derived booleans: onLayoutChanged fires
        // before the booleans that depend on it are re-evaluated.
        if (layout === "orb") {
            implicitWidth = 280;
            implicitHeight = 280;
        } else if (layout === "hero") {
            implicitWidth = 440;
            implicitHeight = 180;
        } else if (layout === "flip") {
            implicitWidth = 380;
            implicitHeight = 200;
        } else if (layout === "analog") {
            implicitWidth = 320;
            implicitHeight = 300;
        } else if (layout === "ios") {
            implicitWidth = 460;
            implicitHeight = 190;
        } else if (layout === "android") {
            implicitWidth = 380;
            implicitHeight = 290;
        } else if (layout === "outline") {
            implicitWidth = 460;
            implicitHeight = 180;
        } else {
            implicitWidth = Config.fontSizeNormal * 23;
            implicitHeight = 100;
        }
    }

    implicitWidth: orb ? 280 : hero || flip ? 380 : analog ? 320 : ios ? 460 : android ? 380 : outline ? 460 : Config.fontSizeNormal * 23
    implicitHeight: orb ? 280 : hero ? 180 : flip ? 200 : analog ? 300 : ios ? 190 : android ? 290 : outline ? 180 : 100
    radius: layout === "orb" ? width / 2 : WidgetTheme.current.radius
    color: WidgetTheme.current.background
    border.width: WidgetTheme.current.borderWidth
    border.color: WidgetTheme.current.borderColor

    Component.onCompleted: syncSize()
    onLayoutChanged: syncSize()

    Timer {
        interval: 1000
        running: root.visible
        repeat: true
        onTriggered: root.now = new Date()
    }

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        Loader {
            anchors.fill: parent
            sourceComponent: root.orb ? orbComponent : root.hero ? heroComponent : root.ios ? iosComponent : root.android ? androidComponent : root.outline ? outlineComponent : root.flip ? flipComponent : root.analog ? analogComponent : compactComponent
        }

        Component {
            id: iosComponent

            // iOS lock screen: small date above, large light time below.
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.dateText !== ""
                    text: root.dateText
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    font.capitalization: Font.AllUppercase
                    color: Config.subtextColor
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.timeText
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIconLarge * (root.showSeconds ? 1.8 : 2.3)
                    font.weight: Font.Light
                    color: Config.textColor
                }
            }
        }

        Component {
            id: androidComponent

            // Android lock screen: very large stacked hours and minutes.
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.hoursText
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIconLarge * 2.8
                    font.bold: true
                    color: Config.textColor
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Config.padding

                    Text {
                        text: root.minutesText + (root.showSeconds ? ":" + root.secondsText : "")
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeIconLarge * (root.showSeconds ? 2.2 : 2.8)
                        font.bold: true
                        color: Config.textColor
                    }

                    Text {
                        visible: root.suffixText !== ""
                        Layout.alignment: Qt.AlignBottom
                        Layout.bottomMargin: Config.padding
                        text: root.suffixText
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeNormal
                        font.bold: true
                        color: WidgetTheme.current.accent
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.dateText !== ""
                    text: root.dateText
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                }
            }
        }

        Component {
            id: outlineComponent

            // Outline time, in the style's accent color.
            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.timeText
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIconLarge * 2.2
                    font.bold: true
                    color: "transparent"
                    style: Text.Outline
                    styleColor: WidgetTheme.current.accent
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.dateText !== ""
                    text: root.dateText
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                }
            }
        }

        Component {
            id: compactComponent

            RowLayout {
                anchors.fill: parent
                spacing: Config.spacing

                AnalogClock {
                    visible: Config.desktopWidgetAnalog
                    Layout.preferredWidth: Config.fontSizeIconLarge * 2.2
                    Layout.preferredHeight: Layout.preferredWidth
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        text: root.timeText
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeIconLarge
                        font.bold: true
                        color: Config.textColor
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: root.dateText !== ""
                        text: root.dateText
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall
                        color: Config.subtextColor
                        elide: Text.ElideRight
                    }
                }
            }
        }

        Component {
            id: heroComponent

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.timeText
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIconLarge * 2.1
                    font.bold: true
                    color: Config.textColor
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.dateText !== ""
                    text: root.dateText
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeNormal
                    color: Config.subtextColor
                }
            }
        }

        Component {
            id: analogComponent

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Config.spacing

                AnalogClock {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: Config.fontSizeIconLarge * 6.2
                    Layout.preferredHeight: Layout.preferredWidth
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.timeText
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeIconLarge
                    font.bold: true
                    color: Config.textColor
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.dateText !== ""
                    text: root.dateText
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                }
            }
        }

        Component {
            id: flipComponent

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Config.spacing

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Math.round(Config.padding / 2)

                    Repeater {
                        model: root.flipParts

                        Rectangle {
                            required property var modelData
                            readonly property bool separator: modelData.text === ":"

                            Layout.preferredWidth: separator ? Math.round(Config.fontSizeNormal * 0.8) : Config.fontSizeIconLarge * 2.4
                            Layout.preferredHeight: Config.fontSizeIconLarge * 3
                            radius: separator ? 0 : Math.min(WidgetTheme.current.radius, Config.radiusLarge)
                            color: separator ? "transparent" : Qt.alpha(Config.textColor, 0.08)
                            border.width: separator ? 0 : 1
                            border.color: Config.barGlassBorder

                            Text {
                                anchors.centerIn: parent
                                text: modelData.text
                                font.family: Config.font
                                font.pixelSize: separator ? Config.fontSizeIconLarge : Config.fontSizeIconLarge * 1.8
                                font.bold: true
                                color: Config.textColor
                            }
                        }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.dateText !== ""
                    text: root.dateText
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                }
            }
        }

        Component {
            id: orbComponent

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 0

                AnalogClock {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: Config.fontSizeIconLarge * 4.8
                    Layout.preferredHeight: Layout.preferredWidth
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.timeText
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeLarge + 2
                    font.bold: true
                    color: Config.textColor
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    visible: root.dateText !== ""
                    text: root.dateText
                    font.family: Config.font
                    font.pixelSize: Math.round(Config.fontSizeSmall * 0.85)
                    color: Config.subtextColor
                }
            }
        }
    }
}

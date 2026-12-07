pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "../../../components/"

// Quick Settings page for the browser remote desktop: start/stop the session,
// copy or open its token link, and show a QR for a phone on the LAN.
Item {
    id: root

    signal backRequested

    property string qrPath: ""
    property string pendingQr: ""

    readonly property bool on: RemoteDesktopService.active

    function updateQr(): void {
        if (!on || RemoteDesktopService.url === "") {
            qrPath = "";
            pendingQr = "";
            return;
        }
        const path = RemoteDesktopService.runtimeDir + "/lyne-remote-desktop-qr-" + Date.now() + ".png";
        pendingQr = path;
        qrProc.command = ["qrencode", "-o", path, "-t", "PNG32", "-s", "6", "-m", "2", "--", RemoteDesktopService.url];
        qrProc.running = true;
    }

    function copyLink(): void {
        if (RemoteDesktopService.url !== "")
            Quickshell.execDetached(["wl-copy", "--", RemoteDesktopService.url]);
    }

    function openLink(): void {
        if (RemoteDesktopService.url !== "")
            Quickshell.execDetached(["xdg-open", RemoteDesktopService.url]);
    }

    Component.onCompleted: updateQr()

    Connections {
        target: RemoteDesktopService

        function onUrlChanged() {
            root.updateQr();
        }
    }

    Process {
        id: qrProc
        onExited: code => {
            if (code === 0)
                root.qrPath = root.pendingQr;
        }
    }

    Layout.fillWidth: true
    implicitHeight: main.implicitHeight

    ColumnLayout {
        id: main
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Config.spacing

        PageHeader {
            Layout.bottomMargin: Config.padding
            icon: "\u{f08b9}"
            title: I18n.tr("Remote desktop")
            subtitle: root.on ? I18n.tr("LAN · %1", RemoteDesktopService.host) : I18n.tr("Browser · no client app")
            onBackClicked: root.backRequested()
        }

        Card {
            Layout.fillWidth: true

            CardHeader {
                icon: "\u{f08b9}"
                title: RemoteDesktopService.busy ? (root.on ? I18n.tr("Stopping…") : I18n.tr("Starting…")) : root.on ? I18n.tr("Session active") : I18n.tr("Session off")
                subtitle: root.on ? I18n.tr("Token-protected · LAN only") : I18n.tr("Share this screen in a browser")
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Config.spacing

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: linkText.implicitHeight + Config.padding * 2
                    radius: Config.radius
                    color: Config.surface1Color

                    Text {
                        id: linkText
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: Config.padding
                        text: root.on ? RemoteDesktopService.url : I18n.tr("No link yet")
                        elide: Text.ElideMiddle
                        font.family: Config.font
                        font.pixelSize: Config.fontSizeSmall
                        color: root.on ? Config.textColor : Config.subtextColor
                    }
                }

                ActionButton {
                    visible: root.on
                    icon: "\u{f018f}"
                    size: Config.fontSizeIconSmall * 2
                    onClicked: root.copyLink()
                }

                ActionButton {
                    visible: root.on
                    icon: "\u{f03cc}"
                    size: Config.fontSizeIconSmall * 2
                    onClicked: root.openLink()
                }
            }

            Text {
                Layout.fillWidth: true
                visible: !root.on
                text: I18n.tr("Start a session to create a private link. Anyone on this LAN with the link can view and control the screen.")
                wrapMode: Text.WordWrap
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Config.spacing

                ActionButton {
                    visible: !root.on
                    icon: "\u{f040a}"
                    text: RemoteDesktopService.busy ? I18n.tr("Starting…") : I18n.tr("Start session")
                    baseColor: Config.accentColor
                    hoverColor: Qt.lighter(Config.accentColor, 1.1)
                    textColor: Config.textReverseColor
                    hoverTextColor: Config.textReverseColor
                    enabled: !RemoteDesktopService.busy
                    onClicked: RemoteDesktopService.start()
                }

                ActionButton {
                    visible: root.on
                    icon: "\u{f0450}"
                    text: I18n.tr("New link")
                    enabled: !RemoteDesktopService.busy
                    onClicked: RemoteDesktopService.rotate()
                }

                ActionButton {
                    visible: root.on
                    icon: "\u{f018f}"
                    text: I18n.tr("Copy")
                    enabled: !RemoteDesktopService.busy
                    onClicked: root.copyLink()
                }

                Item {
                    Layout.fillWidth: true
                }

                ActionButton {
                    visible: root.on
                    icon: "\u{f04db}"
                    text: I18n.tr("Stop")
                    baseColor: Qt.alpha(Config.errorColor, 0.14)
                    hoverColor: Qt.alpha(Config.errorColor, 0.24)
                    textColor: Config.errorColor
                    hoverTextColor: Config.errorColor
                    enabled: !RemoteDesktopService.busy
                    onClicked: RemoteDesktopService.stop()
                }
            }

            Text {
                Layout.fillWidth: true
                visible: RemoteDesktopService.error !== ""
                text: RemoteDesktopService.error
                wrapMode: Text.WordWrap
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.errorColor
            }
        }

        Card {
            Layout.fillWidth: true
            visible: root.on && root.qrPath !== ""

            CardHeader {
                icon: "\u{f0432}"
                title: I18n.tr("Scan to connect")
                subtitle: I18n.tr("Same Wi-Fi")
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Config.padding * 2

                Rectangle {
                    Layout.preferredWidth: 140
                    Layout.preferredHeight: 140
                    radius: Config.radius
                    color: "white"

                    Image {
                        anchors.fill: parent
                        anchors.margins: Config.padding
                        source: root.qrPath !== "" ? "file://" + root.qrPath : ""
                        fillMode: Image.PreserveAspectFit
                        cache: false
                        asynchronous: true
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: I18n.tr("Scan with a phone or tablet on the same Wi-Fi. Any browser works; no app needed. Start a new session to invalidate this link.")
                    wrapMode: Text.WordWrap
                    font.family: Config.font
                    font.pixelSize: Config.fontSizeSmall
                    color: Config.subtextColor
                }
            }
        }

        Text {
            Layout.fillWidth: true
            text: I18n.tr("Remote desktop stays on the LAN: keep it private and stop it when you are done. For access outside, use the VPN or an SSH tunnel.")
            wrapMode: Text.WordWrap
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
        }
    }
}

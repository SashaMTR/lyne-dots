pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import "../../../components/"

// Share the current Wi-Fi network: a QR code phones can scan, and the
// password in clear for typing. The PSK is read from NetworkManager with
// nmcli -s (the session is allowed to see its own secrets).
Popup {
    id: root

    property string ssid: ""
    property string password: ""
    property string qrPath: ""
    property string _nextQrPath: ""
    property string error: ""
    property bool loading: false
    property int cacheToken: 0

    width: Math.min(360, (parent?.width ?? 360) - Config.padding * 4)
    height: content.implicitHeight + Config.padding * 4
    modal: true
    dim: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    padding: Config.padding * 2

    function openFor(name: string): void {
        ssid = name;
        password = "";
        qrPath = "";
        error = "";
        loading = true;
        open();
        credProc.command = ["bash", "-c", "name=$(nmcli -t -f NAME,TYPE connection show --active | awk -F: '$2==\"802-11-wireless\"{print $1; exit}'); psk=$(nmcli -s -g 802-11-wireless-security.psk connection show \"$name\" 2>/dev/null); printf '%s\\n%s\\n' \"$name\" \"$psk\""];
        credProc.running = true;
    }

    function _escape(value: string): string {
        return value.replace(/([\\;,:\"])/g, "\\$1");
    }

    function _makeQr(): void {
        const hasPassword = password !== "" && password !== "--";
        const payload = "WIFI:T:WPA;S:" + _escape(ssid) + ";P:" + (hasPassword ? _escape(password) : "") + ";H:false;;";
        cacheToken++;
        _nextQrPath = Quickshell.env("HOME") + "/.cache/lyne-wifi-qr-" + Quickshell.processId + "-" + cacheToken + ".png";
        qrPath = "";
        qrProc.command = ["qrencode", "-o", _nextQrPath, "-t", "PNG32", "-s", "8", "-m", "2", "--", payload];
        qrProc.running = true;
    }

    background: Rectangle {
        color: Config.cardColor
        border.width: 1
        border.color: Config.surface2Color
        radius: Config.radiusLarge
    }

    contentItem: ColumnLayout {
        id: content
        spacing: Config.spacing

        Text {
            Layout.fillWidth: true
            text: I18n.tr("Share “%1”", root.ssid)
            elide: Text.ElideRight
            font.family: Config.font
            font.pixelSize: Config.fontSizeLarge
            font.bold: true
            color: Config.textColor
        }

        Text {
            visible: root.error !== ""
            Layout.fillWidth: true
            text: root.error
            wrapMode: Text.WordWrap
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.errorColor
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 260
            implicitHeight: 260
            radius: Config.radiusLarge
            color: "white"

            Image {
                anchors.centerIn: parent
                width: parent.width - Config.padding * 4
                height: parent.height - Config.padding * 4
                source: root.qrPath !== "" ? "file://" + root.qrPath : ""
                fillMode: Image.PreserveAspectFit
                cache: false
                asynchronous: true
            }

            Text {
                anchors.centerIn: parent
                visible: root.loading || root.qrPath === ""
                text: root.loading ? I18n.tr("Reading the password…") : root.error
                wrapMode: Text.WordWrap
                width: parent.width - Config.padding * 4
                horizontalAlignment: Text.AlignHCenter
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: "#555555"
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Config.spacing

            Text {
                Layout.fillWidth: true
                text: root.password !== "" && root.password !== "--" ? root.password : I18n.tr("Open network")
                elide: Text.ElideMiddle
                font.family: Config.font
                font.pixelSize: Config.fontSizeSmall
                color: Config.subtextColor
            }

            ActionButton {
                visible: root.password !== "" && root.password !== "--"
                icon: "󰆏"
                text: I18n.tr("Copy")
                onClicked: Quickshell.execDetached(["wl-copy", "--", root.password]);
            }
        }

        Text {
            Layout.fillWidth: true
            text: I18n.tr("Scan this code with a phone camera to join the network.")
            wrapMode: Text.WordWrap
            font.family: Config.font
            font.pixelSize: Config.fontSizeSmall
            color: Config.subtextColor
        }
    }

    Process {
        id: credProc
        stdout: StdioCollector {
            id: credOut
        }
        stderr: StdioCollector {
            id: credErr
        }
        onExited: code => {
            const lines = credOut.text.split("\n");
            const psk = (lines[1] ?? "").trim();
            if (code !== 0 || (lines[0] ?? "").trim() === "") {
                root.loading = false;
                root.error = credErr.text.trim() || I18n.tr("Can't read this network's password");
                return;
            }
            root.password = psk === "--" ? "" : psk;
            root.loading = false;
            root._makeQr();
        }
    }

    Process {
        id: qrProc
        onExited: code => {
            if (code !== 0) {
                root.password = "";
                root.error = I18n.tr("qrencode couldn't create the QR code");
                return;
            }
            // The file exists now: changing the source earlier made Image
            // fail before qrencode had written it.
            root.qrPath = root._nextQrPath;
        }
    }
}

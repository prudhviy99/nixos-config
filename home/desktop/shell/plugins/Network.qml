import QtQuick
import Quickshell
import Quickshell.Networking
import "../components"
import ".."

// Wi-Fi / wired status; click for the network panel (connect, password, toggle).
Pill {
    id: root
    required property string screenName
    active: pop.open
    onClicked: Popouts.toggle("wifi", screenName)

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var current: wifi ? wifi.networks.values.find(n => n.connected) ?? null : null

    function signalIcon(s) { return s >= 0.75 ? "󰤨" : s >= 0.5 ? "󰤥" : s >= 0.25 ? "󰤢" : "󰤟"; }
    function secured(n) { return n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Unknown; }

    Icon {
        text: root.wired ? "󰈀" : !Networking.wifiEnabled ? "󰤮" : root.current ? root.signalIcon(root.current.signalStrength) : "󰤯"
        color: !Networking.wifiEnabled || (!root.current && !root.wired) ? Theme.muted : Theme.text
    }
    Label {
        text: root.wired ? "wired" : root.current ? root.current.name : Networking.wifiEnabled ? "offline" : "off"
        color: root.current || root.wired ? Theme.text : Theme.muted
        width: Math.min(implicitWidth, 130); elide: Text.ElideRight
    }

    Popout {
        id: pop
        name: "wifi"
        screenName: root.screenName
        anchorItem: root
        property string pending: ""   // network asking for a password
        property string error: ""
        onOpenChanged: { pending = ""; error = ""; }

        Binding { target: root.wifi; property: "scannerEnabled"; value: pop.open; when: root.wifi !== null }

        PanelHeader {
            title: "Wi-Fi"
            subtitle: root.current ? "Connected to " + root.current.name : Networking.wifiEnabled ? "Not connected" : "Off"
            showToggle: true
            checked: Networking.wifiEnabled
            onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
        }
        Divider { visible: Networking.wifiEnabled }

        Text {
            visible: pop.error !== ""
            width: parent.width; wrapMode: Text.Wrap
            text: pop.error; color: Theme.red; font.family: Theme.font; font.pixelSize: 10
        }

        Flickable {
            visible: Networking.wifiEnabled
            width: parent.width
            height: Math.min(contentHeight, 340)
            contentHeight: list.implicitHeight
            clip: true
            Column {
                id: list
                width: parent.width
                spacing: 2
                Repeater {
                    model: root.wifi ? root.wifi.networks.values
                        .filter(n => n.name && n.name.trim() !== "")
                        .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)) : []
                    ListItem {
                        id: item
                        required property var modelData
                        readonly property bool asking: pop.pending === modelData.name
                        icon: root.signalIcon(modelData.signalStrength)
                        title: modelData.name
                        subtitle: modelData.connected ? "connected"
                                : modelData.stateChanging ? "connecting…"
                                : modelData.known ? "saved" : ""
                        trailing: root.secured(modelData) ? "󰌾" : ""
                        highlighted: modelData.connected
                        extraHeight: asking ? 42 : 0
                        onClicked: {
                            pop.error = "";
                            if (modelData.connected) modelData.disconnect();
                            else if (modelData.known || !root.secured(modelData)) modelData.connect();
                            else { pop.pending = modelData.name; pw.text = ""; pw.forceActiveFocus(); }
                        }
                        Connections {
                            target: item.modelData
                            function onConnectionFailed(reason) {
                                pop.error = "Couldn't connect to " + item.modelData.name + ": " + ConnectionFailReason.toString(reason);
                                if (reason === ConnectionFailReason.NoSecrets) { pop.pending = item.modelData.name; pw.forceActiveFocus(); }
                            }
                        }
                        Rectangle {
                            visible: item.asking
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 }
                            height: 34
                            radius: 8; color: Theme.bgAlt; border.width: 1; border.color: Theme.accent
                            TextInput {
                                id: pw
                                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                verticalAlignment: TextInput.AlignVCenter
                                echoMode: TextInput.Password
                                color: Theme.text; font.family: Theme.font; font.pixelSize: 12
                                Text { visible: !pw.text; anchors.verticalCenter: parent.verticalCenter; text: "password · Enter to connect"; color: Theme.dim; font: pw.font }
                                Keys.onReturnPressed: { item.modelData.connectWithPsk(text); pop.pending = ""; }
                                Keys.onEscapePressed: pop.pending = ""
                            }
                        }
                    }
                }
            }
        }
        Divider {}
        ListItem {
            icon: "󰒓"; title: "Network settings"; iconColor: Theme.muted
            onClicked: { Popouts.close(); Quickshell.execDetached(["nm-connection-editor"]); }
        }
    }
}

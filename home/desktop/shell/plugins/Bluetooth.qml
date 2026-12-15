import QtQuick
import Quickshell
import Quickshell.Bluetooth
import "../components"
import ".."

// Bluetooth status; click for devices (connect / pair / battery) and scanning.
Pill {
    id: root
    required property string screenName
    active: pop.open
    onClicked: Popouts.toggle("bluetooth", screenName)

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter !== null && adapter.enabled
    readonly property var devices: adapter ? adapter.devices.values : []
    readonly property var connected: devices.filter(d => d.connected)

    function deviceIcon(icon) {
        if (/head|audio-card/.test(icon)) return "󰋋";
        if (/mouse/.test(icon)) return "󰍽";
        if (/keyboard/.test(icon)) return "󰌌";
        if (/phone/.test(icon)) return "󰏲";
        if (/gaming|joystick/.test(icon)) return "󰊗";
        return "󰂯";
    }

    Icon { text: !root.on ? "󰂲" : root.connected.length ? "󰂱" : "󰂯"; color: !root.on ? Theme.dim : root.connected.length ? Theme.accent : Theme.text }
    Label {
        visible: root.connected.length > 0
        text: root.connected.length ? root.connected[0].name : ""
        color: Theme.accent
        width: Math.min(implicitWidth, 110); elide: Text.ElideRight
    }

    Popout {
        id: pop
        name: "bluetooth"
        screenName: root.screenName
        anchorItem: root
        onOpenChanged: if (!open && root.adapter && root.adapter.discovering) root.adapter.discovering = false

        PanelHeader {
            title: "Bluetooth"
            subtitle: !root.on ? "Off" : root.connected.length ? root.connected.length + " connected" : "On"
            showToggle: true
            checked: root.on
            onToggled: if (root.adapter) root.adapter.enabled = !root.adapter.enabled
        }
        Divider { visible: root.on }

        Column {
            visible: root.on
            width: parent.width
            spacing: 2
            Repeater {
                model: root.devices
                    .filter(d => d.paired || d.connected || (root.adapter && root.adapter.discovering))
                    .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired))
                ListItem {
                    required property var modelData
                    icon: root.deviceIcon(modelData.icon)
                    title: modelData.name || modelData.address
                    subtitle: modelData.pairing ? "pairing…"
                            : modelData.state === BluetoothDeviceState.Connecting ? "connecting…"
                            : modelData.connected ? "connected" + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "")
                            : modelData.paired ? "paired" : "new · click to pair"
                    highlighted: modelData.connected
                    onClicked: {
                        if (modelData.connected) modelData.disconnect();
                        else if (modelData.paired) modelData.connect();
                        else { modelData.trusted = true; modelData.pair(); }
                    }
                }
            }
            Text {
                visible: root.adapter !== null && root.devices.filter(d => d.paired).length === 0 && !root.adapter.discovering
                text: "No paired devices yet — scan to find one."
                color: Theme.muted; font.family: Theme.font; font.pixelSize: 11
                leftPadding: 12; topPadding: 4; bottomPadding: 4
            }
        }
        Divider { visible: root.on }
        ListItem {
            visible: root.on
            icon: root.adapter && root.adapter.discovering ? "󰑓" : "󰂰"
            title: root.adapter && root.adapter.discovering ? "Scanning… (click to stop)" : "Scan for devices"
            iconColor: Theme.muted
            onClicked: root.adapter.discovering = !root.adapter.discovering
        }
    }
}

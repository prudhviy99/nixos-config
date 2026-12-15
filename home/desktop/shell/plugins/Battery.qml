import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import "../components"
import ".."

// Battery (hidden on desktops); click for details + a brightness slider.
Pill {
    id: root
    required property string screenName
    readonly property var dev: UPower.displayDevice
    readonly property bool present: dev && dev.isLaptopBattery && dev.isPresent
    readonly property real pct: dev ? dev.percentage : 0
    readonly property bool charging: dev && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged || dev.state === UPowerDeviceState.PendingCharge)
    readonly property color tone: charging ? Theme.green : pct <= 0.1 ? Theme.red : pct <= 0.2 ? Theme.orange : Theme.text
    visible: present
    active: pop.open
    accentColor: tone
    onClicked: Popouts.toggle("battery", screenName)

    function icon() {
        if (charging) return "󰂄";
        const i = ["󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"];
        return i[Math.min(9, Math.floor(pct * 10))];
    }
    function duration(s) {
        if (!s || s <= 0) return "";
        const h = Math.floor(s / 3600), m = Math.round((s % 3600) / 60);
        return h > 0 ? h + "h " + m + "m" : m + "m";
    }

    Icon { text: root.icon(); color: root.tone }
    Label { text: Math.round(root.pct * 100) + "%"; color: root.tone }

    property int limit: 0
    FileView {
        id: limitFile
        path: "/sys/class/power_supply/BAT0/charge_control_end_threshold"
        printErrors: false
        onLoaded: root.limit = parseInt(text()) || 0
    }
    Connections { target: ShellState; function onChargeTickChanged() { limitFile.reload(); } }

    property real brightness: 0
    Process {
        id: readB
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector { onStreamFinished: { const p = text.split(",")[3]; if (p) root.brightness = parseInt(p) / 100; } }
    }

    Popout {
        id: pop
        name: "battery"
        screenName: root.screenName
        anchorItem: root
        panelWidth: 300
        onOpenChanged: if (open) { readB.running = true; limitFile.reload(); }

        Row {
            spacing: 14
            Text { text: root.icon(); color: root.tone; font.family: Theme.font; font.pixelSize: 34 }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: Math.round(root.pct * 100) + "%"; color: Theme.text; font.family: Theme.font; font.pixelSize: 20; font.bold: true }
                Text {
                    text: root.charging
                        ? (root.dev.state === UPowerDeviceState.FullyCharged ? "Fully charged" : "Charging" + (root.duration(root.dev.timeToFull) ? " · full in " + root.duration(root.dev.timeToFull) : ""))
                        : "On battery" + (root.duration(root.dev.timeToEmpty) ? " · " + root.duration(root.dev.timeToEmpty) + " left" : "")
                    color: Theme.muted; font.family: Theme.font; font.pixelSize: 11
                }
            }
        }
        Text {
            text: (root.dev && root.dev.changeRate ? Math.abs(root.dev.changeRate).toFixed(1) + " W" : "")
                + (root.dev && root.dev.healthSupported ? "  ·  health " + Math.round(root.dev.healthPercentage) + "%" : "")

            color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
        }
        Divider { visible: root.limit > 0 }
        Item {
            visible: root.limit > 0
            width: parent.width; height: 52
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: "Charge limit"; color: Theme.text; font.family: Theme.font; font.pixelSize: 12 }
                Text {
                    text: root.limit >= 100 ? "charges to full" : root.limit <= 60 ? "best for lifespan" : "balanced"
                    color: Theme.muted; font.family: Theme.font; font.pixelSize: 10
                }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 4
                Repeater {
                    model: [60, 80, 100]
                    Rectangle {
                        required property int modelData
                        readonly property bool sel: Math.abs(root.limit - modelData) < 3
                        width: 46; height: 28; radius: 8
                        color: sel ? Theme.green : (lm.containsMouse ? Theme.hover : Theme.bgAlt)
                        border.width: sel ? 0 : 1; border.color: Theme.line
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Text { anchors.centerIn: parent; text: parent.modelData + "%"; color: parent.sel ? Theme.bg : Theme.text; font.family: Theme.font; font.pixelSize: 11; font.bold: parent.sel }
                        MouseArea {
                            id: lm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { root.limit = parent.modelData; Quickshell.execDetached(["charge-limit", String(parent.modelData)]); }
                        }
                    }
                }
            }
        }
        Divider {}
        Row {
            width: parent.width
            spacing: 10
            Text { text: "󰃠"; color: Theme.yellow; font.family: Theme.font; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
            Slider {
                width: parent.width - 70
                anchors.verticalCenter: parent.verticalCenter
                value: root.brightness
                fill: Theme.yellow
                onMoved: v => { root.brightness = Math.max(0.02, v); Quickshell.execDetached(["brightnessctl", "-q", "set", Math.round(root.brightness * 100) + "%"]); }
            }
            Text { text: Math.round(root.brightness * 100) + "%"; color: Theme.text; font.family: Theme.font; font.pixelSize: 11; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}

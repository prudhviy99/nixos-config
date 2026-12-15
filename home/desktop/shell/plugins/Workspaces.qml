import QtQuick
import Quickshell.Hyprland
import "../components"
import ".."

// Dots for workspaces 1-5 (+ any higher ones in use); the active one stretches
// into an accent pill. Click to switch, scroll to cycle.
Pill {
    id: root
    required property string screenName
    interactive: false
    implicitWidth: dots.implicitWidth + 24

    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === screenName) ?? null
    readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 1
    readonly property var used: Hyprland.workspaces.values.filter(w => w.id > 0).map(w => w.id)
    readonly property int count: Math.max(5, ...used, activeId)

    function go(id) { Hyprland.dispatch(typeof id === "number" ? `hl.dsp.focus({ workspace = ${id} })` : `hl.dsp.focus({ workspace = "${id}" })`); }

    Row {
        id: dots
        spacing: 6
        Repeater {
            model: root.count
            Rectangle {
                required property int index
                readonly property int wsId: index + 1
                readonly property bool active: wsId === root.activeId
                readonly property bool occupied: root.used.indexOf(wsId) !== -1
                anchors.verticalCenter: parent.verticalCenter
                width: active ? 22 : 8
                height: 8
                radius: 4
                color: active ? Theme.accent : occupied ? Theme.muted : Theme.line
                Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutBack } }
                Behavior on color { ColorAnimation { duration: Theme.normal } }
                MouseArea {
                    anchors.fill: parent; anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.go(parent.wsId)
                }
            }
        }
    }
    WheelHandler {
        onWheel: e => root.go(e.angleDelta.y > 0 ? "e-1" : "e+1")
    }
}

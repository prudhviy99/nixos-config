import QtQuick
import Quickshell
import "../components"
import ".."

// Visible only while recording; click to stop.
Pill {
    id: root
    required property string screenName
    visible: ShellState.recording
    active: true
    accentColor: Theme.red
    onClicked: Quickshell.execDetached(["rice-record", "stop"])
    Icon { text: "󰑋"; color: Theme.red; SequentialAnimation on opacity { running: root.visible; loops: Animation.Infinite; NumberAnimation { to: 0.35; duration: 700 } NumberAnimation { to: 1; duration: 700 } } }
    Label { text: "rec"; color: Theme.red }
}

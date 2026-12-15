import QtQuick
import Quickshell
import "../components"
import ".."

// Do-not-disturb (mako mode). Click to toggle.
Pill {
    id: root
    required property string screenName
    onClicked: { ShellState.dnd = !ShellState.dnd; Quickshell.execDetached(["dnd", ShellState.dnd ? "on" : "off"]); }
    Icon { text: ShellState.dnd ? "󰂛" : "󰂚"; color: ShellState.dnd ? Theme.muted : Theme.text }
}

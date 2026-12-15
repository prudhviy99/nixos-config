pragma Singleton
import QtQuick
import Quickshell

// Kanagawa on black — the single source of colors, fonts and motion.
Singleton {
    readonly property color black: "#000000"
    readonly property color bg: "#0d0d12"        // pills / panels
    readonly property color bgAlt: "#16161d"     // inputs, rows
    readonly property color hover: "#1f1f28"
    readonly property color line: "#2a2a37"      // borders
    readonly property color dim: "#54546d"
    readonly property color muted: "#727169"
    readonly property color text: "#dcd7ba"
    readonly property color subtext: "#c8c093"
    readonly property color accent: "#7e9cd8"    // crystal blue
    readonly property color violet: "#957fb8"
    readonly property color pink: "#938aa9"
    readonly property color green: "#98bb6c"
    readonly property color yellow: "#e6c384"
    readonly property color orange: "#ffa066"
    readonly property color red: "#e46876"

    readonly property string font: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 12
    readonly property int iconSize: 14

    readonly property int barHeight: 30
    readonly property int barMargin: 6
    readonly property int radius: 10
    readonly property int panelRadius: 14
    readonly property int panelWidth: 340

    readonly property int fast: 140
    readonly property int normal: 220
}

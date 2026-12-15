import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../components"
import ".."

// Volume; scroll to change, right-click to mute, click for the mixer panel
// (output + mic sliders, per-app volume, output device picker).
Pill {
    id: root
    required property string screenName
    active: pop.open

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.isSink === false && n.audio)
    readonly property real vol: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : false

    PwObjectTracker { objects: [root.sink, root.source].concat(root.outputs).concat(root.streams) }

    function label(n) { return n ? (n.nickname || n.description || n.name) : ""; }
    function icon() { return root.muted ? "󰝟" : root.vol > 0.66 ? "󰕾" : root.vol > 0.33 ? "󰖀" : "󰕿"; }
    function setVol(v) { if (sink && sink.audio) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)); } }

    onClicked: m => {
        if (m.button === Qt.RightButton) { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted; }
        else Popouts.toggle("audio", screenName);
    }
    WheelHandler { onWheel: e => root.setVol(root.vol + (e.angleDelta.y > 0 ? 0.05 : -0.05)) }

    Icon { text: root.icon(); color: root.muted ? Theme.muted : Theme.text }
    Label { text: root.muted ? "muted" : Math.round(root.vol * 100) + "%"; color: root.muted ? Theme.muted : Theme.text }

    component Channel: Item {
        id: ch
        property string glyph
        property string label
        property var node
        width: parent.width; height: 44
        readonly property bool isMuted: node && node.audio ? node.audio.muted : false
        Text {
            id: mute
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            text: ch.isMuted ? "󰝟" : ch.glyph
            color: ch.isMuted ? Theme.muted : Theme.accent
            font.family: Theme.font; font.pixelSize: 16
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (ch.node && ch.node.audio) ch.node.audio.muted = !ch.node.audio.muted }
        }
        Column {
            anchors { left: mute.right; leftMargin: 8; right: pct.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 2
            Text { width: parent.width; text: ch.label; color: Theme.muted; font.family: Theme.font; font.pixelSize: 10; elide: Text.ElideRight }
            Slider {
                width: parent.width
                value: ch.node && ch.node.audio ? ch.node.audio.volume : 0
                fill: ch.isMuted ? Theme.dim : Theme.accent
                onMoved: v => { if (ch.node && ch.node.audio) { ch.node.audio.muted = false; ch.node.audio.volume = v; } }
            }
        }
        Text {
            id: pct
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 34; horizontalAlignment: Text.AlignRight
            text: ch.node && ch.node.audio ? Math.round(ch.node.audio.volume * 100) + "%" : ""
            color: Theme.text; font.family: Theme.font; font.pixelSize: 11
        }
    }

    Popout {
        id: pop
        name: "audio"
        screenName: root.screenName
        anchorItem: root

        PanelHeader { title: "Sound" }
        Channel { glyph: "󰕾"; label: root.sink ? root.label(root.sink) : "Output"; node: root.sink }
        Channel { glyph: "󰍬"; label: root.source ? root.label(root.source) : "Microphone"; node: root.source }

        Divider { visible: root.streams.length > 0 }
        Text { visible: root.streams.length > 0; text: "APPS"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; font.letterSpacing: 1 }
        Repeater {
            model: root.streams
            Channel {
                required property var modelData
                glyph: "󰎆"
                label: modelData.properties["application.name"] || modelData.description || modelData.name
                node: modelData
            }
        }

        Divider { visible: root.outputs.length > 1 }
        Text { visible: root.outputs.length > 1; text: "OUTPUT"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; font.letterSpacing: 1 }
        Repeater {
            model: root.outputs.length > 1 ? root.outputs : []
            ListItem {
                required property var modelData
                icon: /hdmi|displayport/i.test(modelData.name) ? "󰡁" : /bluez|headset|head/i.test(modelData.name) ? "󰋋" : "󰓃"
                title: root.label(modelData)
                highlighted: root.sink === modelData
                onClicked: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
    }
}

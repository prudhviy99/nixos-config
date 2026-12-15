import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Widgets
import "../components"
import ".."

// Now playing (ignores browsers); click for controls.
Pill {
    id: root
    required property string screenName
    readonly property var players: Mpris.players.values.filter(p => !/firefox|chromium|chrome/i.test(p.identity + p.dbusName))
    readonly property var player: players.find(p => p.isPlaying) ?? players[0] ?? null
    visible: player !== null
    active: pop.open
    onClicked: m => {
        if (m.button === Qt.MiddleButton && player) player.togglePlaying();
        else Popouts.toggle("media", screenName);
    }

    Icon { text: root.player && root.player.isPlaying ? "󰎆" : "󰏤"; color: Theme.pink }
    Label {
        text: root.player ? root.player.trackTitle : ""
        color: Theme.pink
        width: Math.min(implicitWidth, 220)
        elide: Text.ElideRight
    }

    Popout {
        id: pop
        name: "media"
        screenName: root.screenName
        anchorItem: root
        panelWidth: 320

        Row {
            spacing: 12
            width: parent.width
            ClippingRectangle {
                width: 72; height: 72; radius: 10
                color: Theme.bgAlt
                Image {
                    anchors.fill: parent
                    source: root.player ? root.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }
            Column {
                width: parent.width - 84
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Text { width: parent.width; text: root.player ? root.player.trackTitle : ""; color: Theme.text; font.family: Theme.font; font.pixelSize: 13; font.bold: true; elide: Text.ElideRight }
                Text { width: parent.width; text: root.player ? root.player.trackArtist : ""; color: Theme.muted; font.family: Theme.font; font.pixelSize: 11; elide: Text.ElideRight }
                Text { width: parent.width; text: root.player ? root.player.identity : ""; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10 }
            }
        }
        Slider {
            width: parent.width
            value: root.player && root.player.length > 0 ? root.player.position / root.player.length : 0
            onMoved: v => { if (root.player && root.player.canSeek) root.player.position = v * root.player.length; }
            Timer {
                running: pop.open && root.player && root.player.isPlaying
                interval: 1000; repeat: true
                onTriggered: if (root.player) root.player.positionChanged()
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 18
            Repeater {
                model: [
                    { g: "󰒮", f: () => root.player.previous() },
                    { g: root.player && root.player.isPlaying ? "󰏤" : "󰐊", f: () => root.player.togglePlaying() },
                    { g: "󰒭", f: () => root.player.next() }
                ]
                Rectangle {
                    required property var modelData
                    required property int index
                    width: index === 1 ? 44 : 36; height: width; radius: width / 2
                    color: index === 1 ? Theme.accent : (ctl.containsMouse ? Theme.hover : Theme.bgAlt)
                    Text { anchors.centerIn: parent; text: parent.modelData.g; color: parent.index === 1 ? Theme.bg : Theme.text; font.family: Theme.font; font.pixelSize: 18 }
                    MouseArea { id: ctl; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (root.player) parent.modelData.f() }
                }
            }
        }
    }
}

import QtQuick
import ".."

// Thin slider with a knob; value 0..1. Emits moved(v) while dragging/scrolling.
Item {
    id: root
    property real value: 0
    property color fill: Theme.accent
    signal moved(real v)
    implicitHeight: 18
    implicitWidth: 200

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 6; radius: 3
        color: Theme.line
        Rectangle {
            width: Math.max(height, track.width * Math.min(1, Math.max(0, root.value)))
            height: parent.height; radius: 3
            color: root.fill
            Behavior on width { enabled: !drag.pressed; NumberAnimation { duration: Theme.fast } }
        }
    }
    Rectangle {
        width: 14; height: 14; radius: 7
        anchors.verticalCenter: parent.verticalCenter
        x: (root.width - width) * Math.min(1, Math.max(0, root.value))
        color: Theme.text
        scale: drag.containsMouse || drag.pressed ? 1.15 : 1
        Behavior on scale { NumberAnimation { duration: Theme.fast } }
    }
    MouseArea {
        id: drag
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function set(mx) { root.moved(Math.min(1, Math.max(0, mx / width))); }
        onPressed: m => set(m.x)
        onPositionChanged: m => { if (pressed) set(m.x); }
        onWheel: w => root.moved(Math.min(1, Math.max(0, root.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}

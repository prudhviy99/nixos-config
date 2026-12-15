import QtQuick
import ".."

// A rounded bar segment. Children go in the row; click/hover are built in.
Rectangle {
    id: pill
    default property alias content: row.data
    property bool active: false          // e.g. its panel is open
    property bool interactive: true
    property color accentColor: Theme.accent
    signal clicked(var mouse)

    property int padding: 11
    implicitWidth: Math.max(implicitHeight, row.implicitWidth + padding * 2)   // icon-only pills are square
    implicitHeight: Theme.barHeight
    radius: Theme.radius
    color: mouse.containsMouse && interactive ? Theme.hover : Qt.rgba(13/255, 13/255, 18/255, 0.92)
    border.width: 1
    border.color: active ? accentColor : Theme.line
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Behavior on border.color { ColorAnimation { duration: Theme.fast } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: pill.interactive
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: pill.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: m => pill.clicked(m)
    }
}

import QtQuick
import ".."

// A hoverable row: icon · title / subtitle · trailing text.
Rectangle {
    id: root
    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property string trailing: ""
    property bool highlighted: false
    property color iconColor: highlighted ? Theme.accent : Theme.text
    default property alias extra: overlay.data
    property int extraHeight: 0          // grow the row to show extra content (e.g. a password field)
    signal clicked(var mouse)

    width: parent ? parent.width : 300
    implicitHeight: Math.max(40, info.implicitHeight + 16) + extraHeight
    Behavior on implicitHeight { NumberAnimation { duration: Theme.fast } }
    radius: Theme.radius
    color: hover.containsMouse ? Theme.hover : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.fast } }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => root.clicked(m)
    }

    Text {
        id: ic
        x: 12; y: (Math.max(40, info.implicitHeight + 16) - height) / 2
        width: 20
        text: root.icon
        color: root.iconColor
        font.family: Theme.font; font.pixelSize: 15
        horizontalAlignment: Text.AlignHCenter
    }
    Column {
        id: info
        anchors { left: ic.right; leftMargin: 12; right: trail.left; rightMargin: 8 }
        y: (Math.max(40, implicitHeight + 16) - implicitHeight) / 2
        Text {
            width: parent.width
            text: root.title
            color: root.highlighted ? Theme.accent : Theme.text
            font.family: Theme.font; font.pixelSize: 12
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            visible: root.subtitle !== ""
            text: root.subtitle
            color: Theme.muted
            font.family: Theme.font; font.pixelSize: 10
            elide: Text.ElideRight
        }
    }
    Text {
        id: trail
        anchors { right: parent.right; rightMargin: 12 }
        y: (Math.max(40, info.implicitHeight + 16) - height) / 2
        text: root.trailing
        color: Theme.muted
        font.family: Theme.font; font.pixelSize: 13
    }
    Item {
        id: overlay
        anchors.fill: parent
    }
}

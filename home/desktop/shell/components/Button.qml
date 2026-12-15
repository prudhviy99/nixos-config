import QtQuick
import ".."

Rectangle {
    id: root
    property string text: ""
    property bool primary: false
    signal clicked()
    implicitWidth: label.implicitWidth + 24
    implicitHeight: 30
    radius: 8
    color: primary ? (m.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
                   : (m.containsMouse ? Theme.hover : Theme.bgAlt)
    border.width: primary ? 0 : 1
    border.color: Theme.line
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.primary ? Theme.bg : Theme.text
        font.family: Theme.font; font.pixelSize: 11; font.bold: root.primary
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}

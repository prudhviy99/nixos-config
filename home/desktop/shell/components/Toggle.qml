import QtQuick
import ".."

// iOS-style switch
Rectangle {
    id: root
    property bool checked: false
    signal toggled()
    implicitWidth: 38; implicitHeight: 22; radius: 11
    color: checked ? Theme.accent : Theme.line
    Behavior on color { ColorAnimation { duration: Theme.fast } }
    Rectangle {
        width: 16; height: 16; radius: 8
        y: 3; x: root.checked ? root.width - width - 3 : 3
        color: root.checked ? Theme.bg : Theme.muted
        Behavior on x { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutBack } }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggled() }
}

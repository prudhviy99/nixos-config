import QtQuick
import ".."

// Panel title on the left, optional switch on the right.
Item {
    id: root
    property string title: ""
    property string subtitle: ""
    property bool showToggle: false
    property bool checked: false
    signal toggled()
    width: parent ? parent.width : 300
    implicitHeight: 36
    Column {
        anchors.verticalCenter: parent.verticalCenter
        Text { text: root.title; color: Theme.text; font.family: Theme.font; font.pixelSize: 14; font.bold: true }
        Text { visible: root.subtitle !== ""; text: root.subtitle; color: Theme.muted; font.family: Theme.font; font.pixelSize: 10 }
    }
    Toggle {
        visible: root.showToggle
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        checked: root.checked
        onToggled: root.toggled()
    }
}

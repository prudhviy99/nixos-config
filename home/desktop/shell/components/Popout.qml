import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

// A panel that drops down under its bar widget: fades + slides in, closes on
// Escape or a click anywhere outside it.
PopupWindow {
    id: root
    required property Item anchorItem
    required property string name
    required property string screenName
    property int panelWidth: Theme.panelWidth
    property string title: ""
    default property alias content: body.data

    readonly property bool open: Popouts.isOpen(name, screenName)

    anchor.item: anchorItem
    anchor.rect.x: anchorItem ? Math.round((anchorItem.width - implicitWidth) / 2) : 0
    anchor.rect.y: anchorItem ? anchorItem.height + 6 : 0
    implicitWidth: panelWidth
    implicitHeight: card.implicitHeight + 16
    color: "transparent"
    visible: false

    onOpenChanged: {
        if (open) { hideTimer.stop(); visible = true; }
        else hideTimer.restart();
    }
    Timer { id: hideTimer; interval: Theme.normal; onTriggered: root.visible = false }

    HyprlandFocusGrab {
        active: root.open
        windows: [root, root.anchorItem ? root.anchorItem.QsWindow.window : null].filter(w => w)
        onCleared: if (root.open) Popouts.close()
    }

    Rectangle {
        id: card
        width: root.panelWidth
        implicitHeight: column.implicitHeight + 28
        radius: Theme.panelRadius
        color: Qt.rgba(13/255, 13/255, 18/255, 0.97)
        border.width: 1
        border.color: Theme.line
        opacity: root.open ? 1 : 0
        transform: Translate { y: root.open ? 0 : -10; Behavior on y { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } } }
        Behavior on opacity { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }

        focus: root.open
        Keys.onEscapePressed: Popouts.close()

        Column {
            id: column
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 12

            Text {
                visible: root.title !== ""
                text: root.title
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: 13
                font.bold: true
            }
            Column {
                id: body
                width: parent.width
                spacing: 8
            }
        }
    }
}

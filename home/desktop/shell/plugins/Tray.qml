import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../components"
import ".."

// System tray icons (apps already covered by the bar are hidden).
Pill {
    id: root
    required property string screenName
    interactive: false
    readonly property var items: SystemTray.items.values.filter(i => !/nm-applet|blueman|network|bluetooth/i.test(i.id))
    visible: items.length > 0

    padding: 4
    Repeater {
        model: root.items
        Rectangle {
            id: btn
            required property var modelData
            width: 26; height: 26; radius: 8
            anchors.verticalCenter: parent ? parent.verticalCenter : undefined
            color: hover.containsMouse ? Theme.hover : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.fast } }
            IconImage {
                anchors.centerIn: parent
                implicitSize: 17
                source: btn.modelData.icon
            }
            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: m => {
                    if (m.button === Qt.LeftButton && !btn.modelData.onlyMenu) btn.modelData.activate();
                    else if (btn.modelData.hasMenu) {
                        const p = btn.mapToItem(null, 0, btn.height + 8);
                        btn.modelData.display(root.QsWindow.window, p.x, p.y);
                    }
                }
            }
        }
    }
}

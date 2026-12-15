import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "plugins"

// The bar. Each plugin is one line — reorder, add or remove them here.
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    visible: ShellState.barVisible
    readonly property string screenName: modelData.name

    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight + Theme.barMargin
    exclusiveZone: implicitHeight
    color: "transparent"
    WlrLayershell.namespace: "qs-bar"

    Item {
        anchors { fill: parent; topMargin: Theme.barMargin; leftMargin: 8; rightMargin: 8 }

        RowLayout {   // left
            anchors { left: parent.left; verticalCenter: parent.verticalCenter }
            spacing: 6
            Workspaces { screenName: bar.screenName }
            Media { screenName: bar.screenName }
        }

        RowLayout {   // center
            anchors.centerIn: parent
            spacing: 6
            Weather { screenName: bar.screenName }
            Clock { screenName: bar.screenName }
        }

        RowLayout {   // right
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 6
            Recording { screenName: bar.screenName }
            Focus { screenName: bar.screenName }
            Agents { screenName: bar.screenName }
            Bluetooth { screenName: bar.screenName }
            Network { screenName: bar.screenName }
            Audio { screenName: bar.screenName }
            Battery { screenName: bar.screenName }
            Dnd { screenName: bar.screenName }
            Tray { screenName: bar.screenName }
        }
    }
}

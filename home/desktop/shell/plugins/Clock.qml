import QtQuick
import Quickshell
import "../components"
import ".."

// Date + time; click for a month calendar.
Pill {
    id: root
    required property string screenName
    active: pop.open
    onClicked: Popouts.toggle("calendar", screenName)

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Label {
        text: Qt.formatDateTime(clock.date, "ddd MMM d   HH:mm")
        font.bold: true
    }

    Popout {
        id: pop
        name: "calendar"
        screenName: root.screenName
        anchorItem: root
        panelWidth: 300

        property date month: new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)
        onOpenChanged: if (open) month = new Date(clock.date.getFullYear(), clock.date.getMonth(), 1)

        Item {
            width: parent.width; height: 34
            Column {
                Text { text: Qt.formatDateTime(clock.date, "dddd"); color: Theme.accent; font.family: Theme.font; font.pixelSize: 11 }
                Text { text: Qt.formatDateTime(clock.date, "d MMMM yyyy"); color: Theme.text; font.family: Theme.font; font.pixelSize: 15; font.bold: true }
            }
        }
        Divider {}
        Item {
            width: parent.width; height: 26
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(pop.month, "MMMM yyyy")
                color: Theme.text; font.family: Theme.font; font.pixelSize: 12; font.bold: true
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 4
                Repeater {
                    model: [ { g: "󰅁", d: -1 }, { g: "󰅂", d: 1 } ]
                    Rectangle {
                        required property var modelData
                        width: 24; height: 24; radius: 6
                        color: nav.containsMouse ? Theme.hover : "transparent"
                        Text { anchors.centerIn: parent; text: parent.modelData.g; color: Theme.muted; font.family: Theme.font; font.pixelSize: 14 }
                        MouseArea {
                            id: nav; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: pop.month = new Date(pop.month.getFullYear(), pop.month.getMonth() + parent.modelData.d, 1)
                        }
                    }
                }
            }
        }
        Grid {
            columns: 7
            columnSpacing: 0
            rowSpacing: 2
            width: parent.width
            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                Text {
                    required property string modelData
                    width: pop.panelWidth / 7 - 4; height: 22
                    text: modelData; color: Theme.dim
                    font.family: Theme.font; font.pixelSize: 10
                    horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                }
            }
            Repeater {
                model: 42
                Rectangle {
                    required property int index
                    readonly property int offset: (pop.month.getDay() + 6) % 7
                    readonly property date day: new Date(pop.month.getFullYear(), pop.month.getMonth(), index - offset + 1)
                    readonly property bool inMonth: day.getMonth() === pop.month.getMonth()
                    readonly property bool today: day.toDateString() === clock.date.toDateString()
                    width: pop.panelWidth / 7 - 4; height: 30
                    radius: 8
                    color: today ? Theme.accent : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: parent.day.getDate()
                        color: parent.today ? Theme.bg : parent.inMonth ? Theme.text : Theme.dim
                        font.family: Theme.font; font.pixelSize: 11; font.bold: parent.today
                    }
                }
            }
        }
    }
}

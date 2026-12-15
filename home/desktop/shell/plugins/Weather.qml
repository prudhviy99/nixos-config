import QtQuick
import Quickshell
import Quickshell.Io
import "../components"
import ".."

// Weather from wttr.in (JSON), refreshed every 15 min; click for details and
// a 3-day forecast.
Pill {
    id: root
    required property string screenName
    property var data: null
    readonly property var now: data ? data.current_condition[0] : null
    visible: now !== null
    active: pop.open
    onClicked: Popouts.toggle("weather", screenName)

    function glyph(code) {
        code = parseInt(code);
        if (code === 113) return "󰖙";
        if (code === 116) return "󰖕";
        if (code === 119 || code === 122) return "󰖐";
        if ([143, 248, 260].includes(code)) return "󰖑";
        if ([200, 386, 389, 392, 395].includes(code)) return "󰖓";
        if ([179, 182, 185, 227, 230, 281, 284, 311, 314, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377].includes(code)) return "󰖘";
        return "󰖗";
    }
    function day(dateStr, i) {
        if (i === 0) return "Today";
        if (i === 1) return "Tomorrow";
        return Qt.formatDate(new Date(dateStr + "T12:00:00"), "dddd");
    }

    Process {
        id: fetch
        command: ["curl", "-sf", "--max-time", "15", "https://wttr.in/?format=j1"]
        stdout: StdioCollector {
            onStreamFinished: { try { root.data = JSON.parse(text); } catch (e) {} }
        }
    }
    Timer { interval: 15 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: fetch.running = true }

    Icon { text: root.now ? root.glyph(root.now.weatherCode) : ""; color: Theme.subtext }
    Label { text: root.now ? root.now.temp_C + "°" : ""; color: Theme.subtext }

    Popout {
        id: pop
        name: "weather"
        screenName: root.screenName
        anchorItem: root
        panelWidth: 300
        onOpenChanged: if (open) fetch.running = true

        Row {
            spacing: 14
            Text { text: root.now ? root.glyph(root.now.weatherCode) : ""; color: Theme.yellow; font.family: Theme.font; font.pixelSize: 40; anchors.verticalCenter: parent.verticalCenter }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text { text: root.now ? root.now.temp_C + "°C" : ""; color: Theme.text; font.family: Theme.font; font.pixelSize: 24; font.bold: true }
                Text { text: root.now ? root.now.weatherDesc[0].value : ""; color: Theme.subtext; font.family: Theme.font; font.pixelSize: 11 }
                Text {
                    text: root.data && root.data.nearest_area ? root.data.nearest_area[0].areaName[0].value : ""
                    color: Theme.muted; font.family: Theme.font; font.pixelSize: 10
                }
            }
        }
        Grid {
            columns: 2; columnSpacing: 18; rowSpacing: 4
            Repeater {
                model: root.now ? [
                    "󰔏  feels " + root.now.FeelsLikeC + "°",
                    "󰖎  " + root.now.humidity + "% humidity",
                    "󰖝  " + root.now.windspeedKmph + " km/h",
                    "󰖜  " + (root.data.weather[0].astronomy[0].sunrise || "") + "  󰖛  " + (root.data.weather[0].astronomy[0].sunset || "")
                ] : []
                Text { required property string modelData; text: modelData; color: Theme.muted; font.family: Theme.font; font.pixelSize: 10 }
            }
        }
        Divider {}
        Repeater {
            model: root.data ? root.data.weather.slice(0, 3) : []
            Item {
                required property var modelData
                required property int index
                width: parent.width; height: 28
                Text { anchors.verticalCenter: parent.verticalCenter; text: root.day(modelData.date, index); color: Theme.text; font.family: Theme.font; font.pixelSize: 12 }
                Text {
                    anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter }
                    text: root.glyph(modelData.hourly[4].weatherCode)
                    color: Theme.yellow; font.family: Theme.font; font.pixelSize: 16
                }
                Text {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: modelData.mintempC + "°  " + modelData.maxtempC + "°"
                    color: Theme.subtext; font.family: Theme.font; font.pixelSize: 12
                }
            }
        }
    }
}

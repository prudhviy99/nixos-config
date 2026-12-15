import QtQuick
import Quickshell
import Quickshell.Io
import "../components"
import ".."

// Pomodoro. State lives in $XDG_RUNTIME_DIR/focus (written by the `focus`
// script, also bound to Super+Ctrl+F); finished sessions are logged to
// ~/.local/state/focus.log for the "today" counter.
Pill {
    id: root
    required property string screenName
    active: pop.open || phase !== ""
    accentColor: phase === "break" ? Theme.green : Theme.yellow
    onClicked: m => {
        if (m.button === Qt.RightButton && phase !== "") run(["focus", "skip"]);
        else Popouts.toggle("focus", screenName);
    }

    property string phase: ""     // "", "work", "break"
    property int endsAt: 0
    property int sessionLength: 25
    property int now: Math.floor(Date.now() / 1000)
    property bool advancing: false
    readonly property int remaining: Math.max(0, endsAt - now)
    readonly property real progress: phase === "" ? 0 : 1 - remaining / ((phase === "work" ? sessionLength : (sessionLength >= 50 ? 10 : 5)) * 60)
    property int todayCount: 0
    property int todayMinutes: 0

    function fmt(s) { const m = Math.floor(s / 60), x = s % 60; return m + ":" + (x < 10 ? "0" : "") + x; }
    function run(cmd) { Quickshell.execDetached(cmd); }

    FileView {
        id: stateFile
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/focus"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const p = text().trim().split(" ");
            root.phase = p[0] || ""; root.endsAt = parseInt(p[1]) || 0; root.sessionLength = parseInt(p[2]) || 25;
            root.advancing = false;
        }
        onLoadFailed: { root.phase = ""; root.endsAt = 0; root.advancing = false; }
    }
    FileView {
        id: logFile
        path: Quickshell.env("HOME") + "/.local/state/focus.log"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const today = Qt.formatDate(new Date(), "yyyy-MM-dd");
            const rows = text().split("\n").filter(l => l.startsWith(today));
            root.todayCount = rows.length;
            root.todayMinutes = rows.reduce((a, l) => a + (parseInt(l.split(" ")[2]) || 0), 0);
        }
    }
    Connections { target: ShellState; function onFocusTickChanged() { stateFile.reload(); logFile.reload(); } }

    Timer {
        running: root.phase !== ""
        interval: 1000; repeat: true; triggeredOnStart: true
        onTriggered: {
            root.now = Math.floor(Date.now() / 1000);
            if (root.remaining === 0 && !root.advancing) { root.advancing = true; root.run(["focus", "skip"]); }
        }
    }

    Icon { text: root.phase === "break" ? "󰅶" : "󰔟"; color: root.phase === "" ? Theme.muted : root.accentColor }
    Label { visible: root.phase !== ""; text: root.fmt(root.remaining); color: root.accentColor; font.bold: true }

    Popout {
        id: pop
        name: "focus"
        screenName: root.screenName
        anchorItem: root
        panelWidth: 280

        Item {
            width: parent.width; height: 170
            Canvas {
                id: ring
                anchors.centerIn: parent
                width: 150; height: 150
                property real p: root.progress
                onPChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d"); c.reset();
                    const r = width / 2 - 7;
                    c.lineWidth = 7; c.lineCap = "round";
                    c.strokeStyle = Theme.line;
                    c.beginPath(); c.arc(width / 2, height / 2, r, 0, 2 * Math.PI); c.stroke();
                    if (p > 0) {
                        c.strokeStyle = root.phase === "break" ? Theme.green : Theme.yellow;
                        c.beginPath(); c.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * p); c.stroke();
                    }
                }
            }
            Column {
                anchors.centerIn: parent
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.phase === "" ? "ready" : root.fmt(root.remaining)
                    color: Theme.text; font.family: Theme.font; font.pixelSize: root.phase === "" ? 18 : 28; font.bold: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.phase === "work" ? "focus · " + root.sessionLength + " min" : root.phase === "break" ? "break" : "pick a session"
                    color: Theme.muted; font.family: Theme.font; font.pixelSize: 10
                }
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            visible: root.phase === ""
            Repeater {
                model: [25, 50, 90]
                Button {
                    required property int modelData
                    text: modelData + " min"; primary: modelData === 25
                    onClicked: root.run(["focus", "start", String(modelData)])
                }
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            visible: root.phase !== ""
            Button { text: root.phase === "work" ? "Skip to break" : "End break"; onClicked: root.run(["focus", "skip"]) }
            Button { text: "Stop"; onClicked: root.run(["focus", "stop"]) }
        }
        Divider {}
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Today  ·  " + root.todayCount + " session" + (root.todayCount === 1 ? "" : "s") + "  ·  " + root.todayMinutes + " min focused"
            color: Theme.muted; font.family: Theme.font; font.pixelSize: 11
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Notifications pause while focusing"
            color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
        }
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// ShellState — shared state pushed in by scripts over IPC (no polling):
//   qs ipc call state setDnd true|false        (dnd script)
//   qs ipc call state setRecording true|false  (rice-record)
//   qs ipc call state focusChanged              (focus)
Singleton {
    id: root
    property bool dnd: false
    property bool recording: false
    property bool barVisible: true
    property int focusTick: 0
    property int chargeTick: 0  // bumped by charge-limit   // bumped by the focus script; Focus plugin re-reads its state

    Process {
        running: true
        command: ["sh", "-c", "makoctl mode 2>/dev/null | grep -qx do-not-disturb && echo on || echo off; pgrep -x wf-recorder >/dev/null && echo rec || echo norec"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.dnd = text.indexOf("on\n") === 0;
                root.recording = text.indexOf("\nrec") !== -1;
            }
        }
    }

    IpcHandler {
        target: "state"
        function setDnd(on: bool): void { root.dnd = on; }
        function setRecording(on: bool): void { root.recording = on; }
        function focusChanged(): void { root.focusTick++; }
        function chargeLimitChanged(): void { root.chargeTick++; }
    }
}

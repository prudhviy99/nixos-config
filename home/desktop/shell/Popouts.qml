pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Which panel is open (one at a time, on one screen). Also reachable over IPC:
//   qs ipc call bar toggle wifi      (wifi | bluetooth | audio | battery | calendar | weather | focus | agents | media)
//   qs ipc call bar close
//   qs ipc call bar toggleBar
Singleton {
    id: root
    property string current: ""
    property string screen: ""

    function toggle(name, screenName) {
        if (current === name && screen === screenName) { current = ""; return; }
        screen = screenName;
        current = name;
    }
    function close() { current = ""; }
    function isOpen(name, screenName) { return current === name && screen === screenName; }

    IpcHandler {
        target: "bar"
        function toggle(name: string): void {
            root.toggle(name, Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "");
        }
        function close(): void { root.close(); }
        function toggleBar(): void { root.close(); ShellState.barVisible = !ShellState.barVisible; }
    }
}

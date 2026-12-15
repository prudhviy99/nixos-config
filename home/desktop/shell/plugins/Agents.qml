import QtQuick
import Quickshell
import Quickshell.Io
import "../components"
import ".."

// AI agents: plan usage and live sessions.
//   Claude Code — 5-hour / weekly plan usage and per-session context, cost and
//                 lines changed, from the `claude-statusline` hook.
//   Codex       — 5-hour / weekly usage from `codex app-server` (`codex-usage`).
//   Running     — other agent CLIs (Grok, Antigravity, …) by process.
// The bar shows Claude's 5-hour usage, colored as it fills up.
Pill {
    id: root
    required property string screenName
    active: pop.open
    onClicked: Popouts.toggle("agents", screenName)

    property var st: ({ now: 0, claude: [], codex: null, running: [] })
    readonly property var claudeRate: (st.claude.find(s => s.rate) || {}).rate || null
    readonly property var liveClaude: st.claude.filter(s => st.now - s.updated < 15 * 60)
    readonly property var others: st.running.filter(r => r.name !== "claude" && r.name !== "codex")
    readonly property real headline: claudeRate && claudeRate.five_hour ? claudeRate.five_hour.used_percentage : -1

    function tone(p) { return p >= 85 ? Theme.red : p >= 60 ? Theme.yellow : Theme.green; }
    function until(epoch) {
        const s = epoch - st.now;
        if (!epoch || s <= 0) return "";
        const d = Math.floor(s / 86400), h = Math.floor((s % 86400) / 3600), m = Math.floor((s % 3600) / 60);
        return "resets in " + (d ? d + "d " + h + "h" : h ? h + "h " + m + "m" : m + "m");
    }
    function home(p) { const h = Quickshell.env("HOME"); return p && p.startsWith(h) ? "~" + p.slice(h.length) : (p || ""); }
    function base(p) { return p ? p.split("/").pop() || "~" : ""; }
    function age(s) { const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60); return h ? h + "h " + m + "m" : m + "m"; }

    Process {
        id: status
        command: ["agents-status"]
        stdout: StdioCollector { onStreamFinished: { try { root.st = JSON.parse(text); } catch (e) {} } }
    }
    Process { id: codexRefresh; command: ["codex-usage"]; onExited: status.running = true }
    Timer { interval: pop.open ? 5000 : 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: status.running = true }
    Timer { interval: 10 * 60 * 1000; running: true; repeat: true; triggeredOnStart: true; onTriggered: codexRefresh.running = true }

    Icon { text: "󰚩"; color: root.headline >= 0 ? root.tone(root.headline) : Theme.violet }
    Label {
        visible: root.headline >= 0
        text: Math.round(root.headline) + "%"
        color: root.tone(root.headline)
    }

    // ---- building blocks -----------------------------------------------------
    component UsageBar: Item {
        id: ub
        property string label
        property real used: -1          // percent, -1 = unknown
        property int resetsAt: 0
        width: parent.width; height: 34
        Text { text: ub.label; color: Theme.muted; font.family: Theme.font; font.pixelSize: 10 }
        Text {
            anchors.right: parent.right
            text: ub.used < 0 ? "–" : Math.round(ub.used) + "% used" + (root.until(ub.resetsAt) ? " · " + root.until(ub.resetsAt) : "")
            color: ub.used < 0 ? Theme.dim : Theme.text; font.family: Theme.font; font.pixelSize: 10
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: 4 }
            height: 6; radius: 3; color: Theme.line
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, ub.used / 100)); height: parent.height; radius: 3
                color: root.tone(ub.used)
                Behavior on width { NumberAnimation { duration: Theme.normal; easing.type: Easing.OutCubic } }
            }
        }
    }
    component SectionTitle: Item {
        id: stt
        property string glyph
        property string title
        property string note
        width: parent.width; height: 22
        Text { id: g; text: stt.glyph; color: Theme.violet; font.family: Theme.font; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
        Text { anchors { left: g.right; leftMargin: 8; verticalCenter: parent.verticalCenter }
            text: stt.title; color: Theme.text; font.family: Theme.font; font.pixelSize: 12; font.bold: true }
        Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: stt.note; color: Theme.muted; font.family: Theme.font; font.pixelSize: 10 }
    }

    Popout {
        id: pop
        name: "agents"
        screenName: root.screenName
        anchorItem: root
        panelWidth: 380
        onOpenChanged: if (open) { status.running = true; if (!codexRefresh.running) codexRefresh.running = true; }

        // ---- Claude Code ----
        SectionTitle {
            glyph: "󰚩"; title: "Claude Code"
            note: root.liveClaude.length ? root.liveClaude.length + " active session" + (root.liveClaude.length > 1 ? "s" : "") : ""
        }
        UsageBar {
            label: "5-hour window"
            used: root.claudeRate && root.claudeRate.five_hour ? root.claudeRate.five_hour.used_percentage : -1
            resetsAt: root.claudeRate && root.claudeRate.five_hour ? root.claudeRate.five_hour.resets_at : 0
        }
        UsageBar {
            label: "Weekly"
            used: root.claudeRate && root.claudeRate.seven_day ? root.claudeRate.seven_day.used_percentage : -1
            resetsAt: root.claudeRate && root.claudeRate.seven_day ? root.claudeRate.seven_day.resets_at : 0
        }
        Text {
            visible: !root.claudeRate
            width: parent.width; wrapMode: Text.Wrap
            text: "Plan usage appears after your next Claude Code reply."
            color: Theme.dim; font.family: Theme.font; font.pixelSize: 10
        }
        Repeater {
            model: root.liveClaude
            Rectangle {
                required property var modelData
                width: parent.width; height: 58; radius: Theme.radius
                color: Theme.bgAlt; border.width: 1; border.color: Theme.line
                Column {
                    anchors { fill: parent; margins: 10 }
                    spacing: 6
                    Item {
                        width: parent.width; height: 14
                        Text {
                            width: parent.width - meta.width - 8; elide: Text.ElideRight
                            text: (modelData.name || root.base(modelData.cwd)) + "  ·  " + modelData.model
                            color: Theme.text; font.family: Theme.font; font.pixelSize: 11
                        }
                        Text {
                            id: meta
                            anchors.right: parent.right
                            text: "$" + (modelData.cost || 0).toFixed(2) + "  +" + modelData.added + " −" + modelData.removed
                            color: Theme.muted; font.family: Theme.font; font.pixelSize: 10
                        }
                    }
                    Item {
                        width: parent.width; height: 16
                        Text { id: cl; text: "context"; color: Theme.dim; font.family: Theme.font; font.pixelSize: 10; anchors.verticalCenter: parent.verticalCenter }
                        Rectangle {
                            anchors { left: cl.right; leftMargin: 8; right: cv.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            height: 4; radius: 2; color: Theme.line
                            Rectangle {
                                width: parent.width * Math.min(1, (modelData.ctx || 0) / 100); height: parent.height; radius: 2
                                color: root.tone(modelData.ctx || 0)
                            }
                        }
                        Text {
                            id: cv
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            text: modelData.ctx == null ? "–" : Math.round(modelData.ctx) + "%  " + Math.round((modelData.ctxTokens || 0) / 1000) + "k"
                            color: Theme.text; font.family: Theme.font; font.pixelSize: 10
                        }
                    }
                }
            }
        }

        Divider {}

        // ---- Codex ----
        SectionTitle {
            glyph: "󰧑"; title: "Codex"
            note: root.st.codex ? (root.st.codex.plan || "") + (root.st.running.filter(r => r.name === "codex").length ? "  ·  running" : "") : "signed out?"
        }
        UsageBar {
            label: "5-hour window"
            used: root.st.codex ? root.st.codex.fiveHour.used : -1
            resetsAt: root.st.codex ? root.st.codex.fiveHour.resetsAt : 0
        }
        UsageBar {
            label: "Weekly"
            used: root.st.codex ? root.st.codex.week.used : -1
            resetsAt: root.st.codex ? root.st.codex.week.resetsAt : 0
        }

        // ---- other agents (process-based) ----
        Divider { visible: root.others.length > 0 }
        Repeater {
            model: root.others
            ListItem {
                required property var modelData
                icon: "󰚩"; iconColor: Theme.violet
                title: modelData.name + "  ·  " + root.base(modelData.cwd)
                subtitle: root.home(modelData.cwd) + "  ·  running " + root.age(modelData.secs)
            }
        }
    }
}

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Running processes grouped by executable, streamed from scripts/procs.py (every 2 s)
Singleton {
    id: root

    property string sortMode: "mem" // "name" | "mem" | "cpu"
    property var groups: []
    property int total: 0
    property var expanded: ({})     // group name -> true
    readonly property var sorted: {
        const list = root.groups.slice();
        if (root.sortMode === "name")
            list.sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: "base" }));
        else if (root.sortMode === "cpu")
            list.sort((a, b) => b.cpu - a.cpu || b.mem - a.mem);
        else
            list.sort((a, b) => b.mem - a.mem);
        return list;
    }
    // biggest value in the active sort column, for the inline ranking bars
    readonly property real maxMem: Math.max(1, ...root.groups.map(g => g.mem))
    readonly property real maxCpu: Math.max(1, ...root.groups.map(g => g.cpu))

    function toggleExpanded(name) {
        const e = Object.assign({}, root.expanded);
        if (e[name]) delete e[name]; else e[name] = true;
        root.expanded = e;
    }

    // SIGTERM one process (the UI always confirms first). Only the user's own processes can be ended.
    function terminate(pid) {
        killer.command = ["kill", "-TERM", String(pid)];
        killer.running = true;
    }
    Process { id: killer }

    Process {
        id: proc
        running: true
        command: ["python3", "-I", Quickshell.shellPath("scripts/procs.py")]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const d = JSON.parse(line);
                    root.total = d.total;
                    root.groups = d.groups;
                } catch (e) {}
            }
        }
        onExited: restartTimer.start()
    }
    Timer {
        id: restartTimer
        interval: 3000
        onTriggered: proc.running = true
    }
}

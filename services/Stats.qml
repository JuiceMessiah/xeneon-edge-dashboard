pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Live system stats, sampled once a second from scripts/stats.sh.
// Rates use the script's own monotonic timestamps (Δbytes / Δt), not the timer interval.
Singleton {
    id: root

    property real cpu: 0          // 0..1
    property real cpuTemp: 0      // °C
    property real gpu: 0          // 0..1
    property real gpuTemp: 0      // °C
    property real ramUsed: 0      // bytes
    property real ramTotal: 1
    property real vramUsed: 0
    property real vramTotal: 1

    // GPU details for game mode
    property real gpuJunction: 0  // °C
    property real gpuMemTemp: 0   // °C
    property real gpuClock: 0     // MHz
    property real gpuMemClock: 0  // MHz
    property real gpuPower: 0     // W
    property real gpuPowerCap: 1  // W
    property real gpuFan: 0       // rpm

    property real diskUsed: 0     // bytes (btrfs: estimate)
    property real diskTotal: 1
    property real diskRead: 0     // bytes/s
    property real diskWrite: 0
    property real diskTemp: 0     // °C (NVMe Composite)

    property string iface: ""
    property real rxRate: 0       // bytes/s
    property real txRate: 0
    readonly property int historyLength: 180 // raw 1 s samples (3 min); the sparkline buckets them
    property var rxHistory: []
    property var txHistory: []

    property var _prev: null      // previous counters + timestamp

    // ONE formatter for every size/rate on the dashboard (bytes, binary units)
    function formatBytes(b, decimals) {
        const units = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (b >= 1024 && i < units.length - 1) { b /= 1024; i++; }
        const d = decimals !== undefined ? decimals : (i === 0 ? 0 : b < 10 ? 1 : 0);
        return b.toFixed(d) + " " + units[i];
    }
    function formatRate(b) {
        return formatBytes(b) + "/s";
    }

    function parse(text) {
        const cur = {};
        for (const line of text.trim().split("\n")) {
            const f = line.trim().split(/\s+/);
            switch (f[0]) {
            case "time": cur.t = Number(f[1]); break;
            case "cpu": {
                const v = f.slice(1).map(Number);
                cur.cpuIdle = v[3] + v[4];
                cur.cpuTotal = v.reduce((a, b) => a + b, 0);
                break;
            }
            case "mem":
                root.ramTotal = Number(f[1]) * 1024;
                root.ramUsed = (Number(f[1]) - Number(f[2])) * 1024;
                break;
            case "gpu":
                root.gpu = Number(f[1]) / 100;
                root.vramUsed = Number(f[2]);
                root.vramTotal = Math.max(1, Number(f[3]));
                break;
            case "gtemp": root.gpuTemp = Number(f[1]) / 1000; break;
            case "gpux":
                root.gpuJunction = Number(f[1]) / 1000;
                root.gpuMemTemp = Number(f[2]) / 1000;
                root.gpuClock = Number(f[3]) / 1e6;
                root.gpuMemClock = Number(f[4]) / 1e6;
                root.gpuPower = Number(f[5]) / 1e6;
                root.gpuPowerCap = Math.max(1, Number(f[6]) / 1e6);
                root.gpuFan = Number(f[7]);
                break;
            case "ctemp": root.cpuTemp = Number(f[1]) / 1000; break;
            case "dtemp": root.diskTemp = Number(f[1]) / 1000; break;
            case "net": root.iface = f[1]; cur.rx = Number(f[2]); cur.tx = Number(f[3]); break;
            case "disk": root.diskTotal = Math.max(1, Number(f[1])); root.diskUsed = Number(f[2]); break;
            case "dio": cur.dr = Number(f[1]) * 512; cur.dw = Number(f[2]) * 512; break;
            }
        }

        const p = root._prev;
        if (p && cur.t > p.t) {
            const dt = cur.t - p.t;
            const dT = cur.cpuTotal - p.cpuTotal;
            if (dT > 0) root.cpu = Math.max(0, Math.min(1, 1 - (cur.cpuIdle - p.cpuIdle) / dT));
            if (cur.rx !== undefined && p.rx !== undefined) {
                root.rxRate = Math.max(0, cur.rx - p.rx) / dt;
                root.txRate = Math.max(0, cur.tx - p.tx) / dt;
                root.rxHistory = root.rxHistory.concat([root.rxRate]).slice(-root.historyLength);
                root.txHistory = root.txHistory.concat([root.txRate]).slice(-root.historyLength);
            }
            if (cur.dr !== undefined && p.dr !== undefined) {
                root.diskRead = Math.max(0, cur.dr - p.dr) / dt;
                root.diskWrite = Math.max(0, cur.dw - p.dw) / dt;
            }
        }
        if (cur.t !== undefined) root._prev = cur;
    }

    Process {
        id: proc
        command: ["sh", Quickshell.shellPath("scripts/stats.sh")]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!proc.running) proc.running = true
    }
}

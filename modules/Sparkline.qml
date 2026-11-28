import QtQuick
import qs.components
import qs.services

// Network activity at a glance: 3-minute window averaged into 3 s buckets, then lightly
// smoothed, drawn as soft filled areas (download teal, upload peach). Square-root scale,
// clamped to the 95th percentile so a single spike can't flatten the rest.
Item {
    id: root

    readonly property int bucket: 3

    function buckets(hist) {
        const out = [];
        for (let i = 0; i < hist.length; i += bucket) {
            const chunk = hist.slice(i, i + bucket);
            out.push(chunk.reduce((a, b) => a + b, 0) / chunk.length);
        }
        // light 3-point moving average on top of the buckets
        return out.map((v, i) => {
            const a = out[Math.max(0, i - 1)], c = out[Math.min(out.length - 1, i + 1)];
            return (a + 2 * v + c) / 4;
        });
    }
    readonly property var rx: buckets(Stats.rxHistory)
    readonly property var tx: buckets(Stats.txHistory)
    readonly property real scaleMax: {
        const all = rx.concat(tx).slice().sort((a, b) => a - b);
        if (!all.length) return 4096;
        const p95 = all[Math.min(all.length - 1, Math.floor(all.length * 0.95))];
        return Math.max(4096, p95 * 1.15);
    }

    onRxChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const slots = Math.ceil(Stats.historyLength / root.bucket);
            const step = width / Math.max(1, slots - 1);
            const top = Math.sqrt(root.scaleMax);
            const yOf = v => height - Math.min(1, Math.sqrt(v) / top) * (height - 2);

            const draw = (series, col) => {
                if (series.length < 2) return;
                const off = slots - series.length;
                const pts = series.map((v, i) => [(off + i) * step, yOf(v)]);
                // smooth curve through midpoints
                ctx.beginPath();
                ctx.moveTo(pts[0][0], height);
                ctx.lineTo(pts[0][0], pts[0][1]);
                for (let i = 1; i < pts.length; i++) {
                    const mx = (pts[i - 1][0] + pts[i][0]) / 2, my = (pts[i - 1][1] + pts[i][1]) / 2;
                    ctx.quadraticCurveTo(pts[i - 1][0], pts[i - 1][1], mx, my);
                }
                const last = pts[pts.length - 1];
                ctx.lineTo(last[0], last[1]);
                ctx.lineTo(last[0], height);
                ctx.closePath();
                const g = ctx.createLinearGradient(0, 0, 0, height);
                g.addColorStop(0, Qt.alpha(col, 0.45));
                g.addColorStop(1, Qt.alpha(col, 0.05));
                ctx.fillStyle = g;
                ctx.fill();
            };
            draw(root.rx, Theme.teal);
            draw(root.tx, Theme.peach);
        }
    }
}

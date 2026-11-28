import QtQuick
import Caelestia
import Caelestia.Services
import qs.components

// Ambient circular visualizer that radiates from behind the disc. Decoration only: low
// opacity, sits behind the controls. Mirrored (bass at the bottom, treble at the top).
// Audio data comes from Caelestia's native cava provider.
Item {
    id: root

    property bool active: true          // wire to playback state
    property real innerRadius: 120      // where bars start (just outside the disc)
    property real maxLength: 60
    property color colorA: Theme.mauve
    property color colorB: Theme.blue
    readonly property int bars: 40      // per half, mirrored -> 80
    readonly property bool animating: !Theme.reducedMotion && (active || peak > 0.01)

    // The provider sits in a Loader so it can be recreated: after suspend/resume PipeWire
    // resets its devices and the provider's capture stream doesn't come back on its own.
    Loader {
        id: cavaLoader
        active: true
        sourceComponent: Item {
            property alias values: provider.values
            CavaProvider {
                id: provider
                bars: root.bars
            }
            ServiceRef {
                service: provider
            }
        }
    }
    readonly property var cavaValues: cavaLoader.item?.values ?? []

    // Watchdog: music is playing but the provider has delivered only silence for 5 s -> recreate it
    property real lastSignal: Date.now()
    onCavaValuesChanged: if (cavaValues.some(v => v > 0.001)) lastSignal = Date.now()
    Timer {
        interval: 2500
        repeat: true
        running: root.active && !Theme.reducedMotion
        onTriggered: {
            if (Date.now() - root.lastSignal > 5000) {
                console.info("Visualizer: no audio data while playing, restarting cava provider");
                root.lastSignal = Date.now();
                cavaLoader.active = false;
                Qt.callLater(() => cavaLoader.active = true);
            }
        }
    }
    onActiveChanged: if (active) lastSignal = Date.now() // give a fresh start time on play

    property var smoothed: new Array(bars).fill(0)
    property real peak: 0

    FrameAnimation {
        running: root.visible && root.animating
        onTriggered: {
            const v = root.active ? root.cavaValues : [];
            const s = root.smoothed.slice();
            let pk = 0;
            for (let i = 0; i < root.bars; i++) {
                const t = Math.max(0, Math.min(1, v[i] || 0));
                s[i] = t > s[i] ? s[i] + (t - s[i]) * 0.55 : s[i] + (t - s[i]) * 0.15; // fast attack, slow decay
                pk = Math.max(pk, s[i]);
            }
            root.smoothed = s;
            root.peak = pk;
            canvas.requestPaint();
        }
    }

    Canvas {
        id: canvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const cx = width / 2, cy = height / 2;
            const n = root.bars, total = n * 2, s = root.smoothed;
            const inner = root.innerRadius;
            ctx.lineCap = "round";
            ctx.lineWidth = Math.max(3, (2 * Math.PI * inner) / total - 5);
            for (let k = 0; k < total; k++) {
                const idx = k < n ? k : total - 1 - k;
                const v = s[idx];
                if (v < 0.015) continue;
                const ang = Math.PI / 2 + (k + 0.5) * (2 * Math.PI / total);
                const r2 = inner + v * root.maxLength;
                ctx.strokeStyle = Qt.tint(root.colorA, Qt.alpha(root.colorB, idx / n));
                ctx.globalAlpha = 0.18 + 0.32 * v;
                ctx.beginPath();
                ctx.moveTo(cx + Math.cos(ang) * inner, cy + Math.sin(ang) * inner);
                ctx.lineTo(cx + Math.cos(ang) * r2, cy + Math.sin(ang) * r2);
                ctx.stroke();
            }
        }
    }
}

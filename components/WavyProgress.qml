import QtQuick

// M3 wavy linear progress: played part is a travelling sine wave (flattens when paused),
// a dot marks the position, then a gap and the flat remaining track. Tap/drag to seek.
Item {
    id: root

    property real progress: 0          // 0..1
    property bool playing: false
    property bool seekable: true
    property color color: Theme.primary
    property color trackColor: Qt.alpha(Theme.text, 0.22)
    signal seekRequested(real fraction)

    property real amplitude: playing && !Theme.reducedMotion ? 4 : 0
    Behavior on amplitude { NumberAnimation { duration: Theme.durLong; easing.type: Easing.OutCubic } }

    readonly property real wavelength: 34
    readonly property real stroke: 5
    readonly property real dotR: 12 // 24px thumb
    property real phase: 0
    property real dragFraction: -1
    readonly property real shown: dragFraction >= 0 ? dragFraction : Math.max(0, Math.min(1, progress))

    implicitHeight: Theme.touchTarget // 64px touch area; the line itself stays thin

    FrameAnimation {
        running: root.visible && (root.playing || root.amplitude > 0.01)
        onTriggered: {
            root.phase = (root.phase + frameTime * 2 * Math.PI * 0.9) % (2 * Math.PI);
            canvas.requestPaint();
        }
    }
    onShownChanged: canvas.requestPaint()
    onAmplitudeChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const w = width, h = height, cy = h / 2;
            const x0 = root.dotR, x1 = w - root.dotR;
            const px = x0 + (x1 - x0) * root.shown;

            // remaining track (flat), after a gap
            const tStart = px + root.dotR + 8;
            if (tStart < x1) {
                ctx.strokeStyle = root.trackColor;
                ctx.lineWidth = root.stroke;
                ctx.lineCap = "round";
                ctx.beginPath();
                ctx.moveTo(tStart, cy);
                ctx.lineTo(x1, cy);
                ctx.stroke();
            }

            // played part: sine wave (amplitude eases in from the left edge so the start is round)
            if (px > x0 + 1) {
                ctx.strokeStyle = root.color;
                ctx.lineWidth = root.stroke;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";
                ctx.beginPath();
                const k = 2 * Math.PI / root.wavelength;
                for (let x = x0; x <= px; x += 1.5) {
                    const ramp = Math.min(1, (x - x0) / 14);
                    const y = cy + Math.sin((x - x0) * k - root.phase) * root.amplitude * ramp;
                    if (x === x0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                }
                ctx.stroke();
            }

            // position dot
            ctx.fillStyle = root.color;
            ctx.beginPath();
            ctx.arc(px, cy, root.dotR, 0, 2 * Math.PI);
            ctx.fill();
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.seekable
        preventStealing: true
        function frac(x) { return Math.max(0, Math.min(1, (x - root.dotR) / (root.width - 2 * root.dotR))); }
        onPressed: mouse => root.dragFraction = frac(mouse.x)
        onPositionChanged: mouse => { if (pressed) root.dragFraction = frac(mouse.x); }
        onReleased: { root.seekRequested(root.dragFraction); root.dragFraction = -1; }
        onCanceled: root.dragFraction = -1
    }
}

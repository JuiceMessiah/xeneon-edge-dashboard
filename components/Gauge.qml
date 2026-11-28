import QtQuick

// M3 circular progress gauge (270° arc, rounded ends, gap between active and track)
Item {
    id: root

    property real value: 0 // 0..1
    property color color: Theme.primary
    property color trackColor: Theme.surfaceHighest
    property real thickness: 18
    property real shown: value
    Behavior on shown { NumberAnimation { duration: Theme.durLong; easing.type: Easing.OutCubic } }
    onShownChanged: canvas.requestPaint()
    onColorChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const r = Math.min(width, height) / 2 - root.thickness / 2 - 2;
            const cx = width / 2, cy = height / 2;
            const start = 0.75 * Math.PI, sweep = 1.5 * Math.PI;
            const v = Math.max(0, Math.min(1, root.shown));
            const gap = 0.10; // radians between active and track
            ctx.lineWidth = root.thickness;
            ctx.lineCap = "round";

            const endActive = start + sweep * v;
            if (v < 0.995) {
                ctx.strokeStyle = root.trackColor;
                ctx.beginPath();
                ctx.arc(cx, cy, r, Math.min(start + sweep, endActive + (v > 0.005 ? gap + 0.08 : 0)), start + sweep);
                ctx.stroke();
            }
            if (v > 0.005) {
                ctx.strokeStyle = root.color;
                ctx.beginPath();
                ctx.arc(cx, cy, r, start, endActive);
                ctx.stroke();
            }
        }
    }
}

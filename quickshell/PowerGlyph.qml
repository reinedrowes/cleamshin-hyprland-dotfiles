import QtQuick

// Power symbol drawn with a canvas so no icon font is needed.
Canvas {
    id: root
    property color color: Theme.fg
    property real strokeWidth: 1.8

    Behavior on color { ColorAnimation { duration: 180 } }
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();

        const w = width;
        const h = height;
        const cx = w / 2;
        const cy = h / 2 + h * 0.06;
        const r = Math.min(w, h) * 0.32;

        ctx.strokeStyle = root.color;
        ctx.lineWidth = root.strokeWidth;
        ctx.lineCap = "round";

        // open ring
        ctx.beginPath();
        ctx.arc(cx, cy, r, -Math.PI / 4, Math.PI * 1.25, false);
        ctx.stroke();

        // vertical stem
        ctx.beginPath();
        ctx.moveTo(cx, 1.5);
        ctx.lineTo(cx, cy);
        ctx.stroke();
    }
}

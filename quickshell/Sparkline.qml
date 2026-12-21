import QtQuick

// Smooth area sparkline used by the dashboard.
Canvas {
    id: root
    property var values: []
    property color color: Theme.accent
    property real maxValue: 100

    onValuesChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onColorChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();

        const vals = root.values || [];
        if (vals.length < 2)
            return;

        const w = width;
        const h = height;
        const step = w / (vals.length - 1);
        const point = (v, i) => [i * step, h - Math.max(0, Math.min(1, v / root.maxValue)) * (h - 2) - 1];

        // filled area
        ctx.beginPath();
        ctx.moveTo(0, h);
        for (let i = 0; i < vals.length; i++) {
            const p = point(vals[i], i);
            ctx.lineTo(p[0], p[1]);
        }
        ctx.lineTo(w, h);
        ctx.closePath();

        const grad = ctx.createLinearGradient(0, 0, 0, h);
        grad.addColorStop(0, Qt.rgba(root.color.r, root.color.g, root.color.b, 0.35));
        grad.addColorStop(1, Qt.rgba(root.color.r, root.color.g, root.color.b, 0.02));
        ctx.fillStyle = grad;
        ctx.fill();

        // line
        ctx.beginPath();
        for (let i = 0; i < vals.length; i++) {
            const p = point(vals[i], i);
            if (i === 0)
                ctx.moveTo(p[0], p[1]);
            else
                ctx.lineTo(p[0], p[1]);
        }
        ctx.strokeStyle = root.color;
        ctx.lineWidth = 1.6;
        ctx.lineJoin = "round";
        ctx.stroke();
    }
}

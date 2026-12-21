import QtQuick

// Speaker / sun glyph for the OSD, drawn without icon fonts.
Canvas {
    id: root
    property string kind: "volume"
    property bool muted: false
    property color color: Theme.fg

    onKindChanged: requestPaint()
    onMutedChanged: requestPaint()
    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();

        const w = width;
        const h = height;
        const cy = h / 2;

        ctx.strokeStyle = root.color;
        ctx.fillStyle = root.color;
        ctx.lineWidth = 1.6;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";

        if (root.kind === "brightness") {
            const cx = w / 2;
            const r = Math.min(w, h) * 0.17;

            ctx.beginPath();
            ctx.arc(cx, cy, r, 0, Math.PI * 2);
            ctx.fill();

            for (let i = 0; i < 8; i++) {
                const a = i * Math.PI / 4;
                ctx.beginPath();
                ctx.moveTo(cx + Math.cos(a) * (r + 3), cy + Math.sin(a) * (r + 3));
                ctx.lineTo(cx + Math.cos(a) * (r + 6), cy + Math.sin(a) * (r + 6));
                ctx.stroke();
            }
        } else {
            // speaker body
            ctx.beginPath();
            ctx.moveTo(w * 0.14, cy - h * 0.10);
            ctx.lineTo(w * 0.26, cy - h * 0.10);
            ctx.lineTo(w * 0.38, cy - h * 0.25);
            ctx.lineTo(w * 0.38, cy + h * 0.25);
            ctx.lineTo(w * 0.26, cy + h * 0.10);
            ctx.lineTo(w * 0.14, cy + h * 0.10);
            ctx.closePath();
            ctx.fill();

            if (root.muted) {
                ctx.beginPath();
                ctx.moveTo(w * 0.52, cy - 4);
                ctx.lineTo(w * 0.70, cy + 4);
                ctx.moveTo(w * 0.70, cy - 4);
                ctx.lineTo(w * 0.52, cy + 4);
                ctx.stroke();
            } else {
                ctx.beginPath();
                ctx.arc(w * 0.40, cy, h * 0.15, -Math.PI / 4, Math.PI / 4);
                ctx.stroke();

                ctx.beginPath();
                ctx.arc(w * 0.40, cy, h * 0.28, -Math.PI / 4, Math.PI / 4);
                ctx.stroke();
            }
        }
    }
}

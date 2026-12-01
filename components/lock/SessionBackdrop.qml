import QtQuick
import qs.core

Item {
    id: root

    Rectangle {
        anchors.fill: parent
        color: Theme.envelopeOpaque
    }

    Canvas {
        anchors.fill: parent
        renderTarget: Canvas.FramebufferObject
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const step = Math.max(44, width / 23);
            for (let index = -5; index < 19; index++) {
                const offset = index * step;
                ctx.beginPath();
                ctx.moveTo(-width * 0.15, height * 0.96 - offset);
                ctx.bezierCurveTo(width * 0.27, height * 0.60 - offset, width * 0.38, height * 0.92 - offset, width * 0.68, height * 0.68 - offset);
                ctx.bezierCurveTo(width * 0.85, height * 0.57 - offset, width * 1.05, height * 0.68 - offset, width * 1.15, height * 0.55 - offset);
                ctx.strokeStyle = index % 4 === 0 ? "rgba(180,190,205,0.11)" : "rgba(180,190,205,0.055)";
                ctx.lineWidth = 1;
                ctx.stroke();
            }
        }
    }
}

import QtQuick
import qs.core

Canvas {
    id: root

    property bool running: true
    property string accessibleName: "In progress"
    property color glyphColor: Theme.textPrimary

    implicitWidth: Design.space24
    implicitHeight: Design.space24

    onGlyphColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const centerX = width / 2;
        const centerY = height / 2;
        const radius = Math.max(1, Math.min(width, height) / 2 - 2);
        ctx.lineWidth = 2;
        ctx.lineCap = "round";
        ctx.strokeStyle = Theme.fillStrong;
        ctx.beginPath();
        ctx.arc(centerX, centerY, radius, 0, Math.PI * 2);
        ctx.stroke();
        ctx.strokeStyle = root.glyphColor;
        ctx.beginPath();
        ctx.arc(centerX, centerY, radius, -Math.PI * 0.8, Math.PI * 0.3);
        ctx.stroke();
    }

    RotationAnimation on rotation {
        from: 0
        to: 360
        duration: Design.progressSpinDuration
        loops: Animation.Infinite
        running: root.running && root.visible && !Design.reducedMotion
    }

    Accessible.name: accessibleName
    Accessible.role: Accessible.ProgressBar
}

import QtQuick
import qs.core

Canvas {
    id: root

    required property var samples
    property color lineColor: Theme.accent
    property bool showBaseline: true
    property bool relativeRange: false

    renderTarget: Canvas.Image

    onPaint: {
        const context = getContext("2d");
        context.reset();
        if (showBaseline) {
            context.strokeStyle = Theme.separatorStrong;
            context.lineWidth = 1;
            context.beginPath();
            context.moveTo(0, height - 1);
            context.lineTo(width, height - 1);
            context.stroke();
        }
        if (!samples || samples.length < 2)
            return;
        const values = samples.map(value => Math.max(0, Number(value) || 0));
        const maximum = Math.max(1, ...values);
        const minimum = relativeRange ? Math.min(...values) : 0;
        const span = relativeRange ? Math.max(maximum - minimum, maximum * 0.08, 1) : maximum;
        const floor = relativeRange ? Math.max(0, minimum - span * 0.15) : 0;
        const ceiling = relativeRange ? maximum + span * 0.15 : maximum;
        const points = samples.map((value, index) => ({
                    x: index * width / Math.max(1, samples.length - 1),
                    y: height - 3 - (Math.max(0, Number(value) || 0) - floor) / Math.max(1, ceiling - floor) * (height - 8)
                }));
        context.strokeStyle = lineColor;
        context.lineWidth = 2;
        context.lineJoin = "round";
        context.beginPath();
        for (let index = 0; index < points.length; ++index) {
            if (index === 0)
                context.moveTo(points[index].x, points[index].y);
            else
                context.lineTo(points[index].x, points[index].y);
        }
        context.stroke();
    }

    onSamplesChanged: requestPaint()
    onLineColorChanged: requestPaint()
    onShowBaselineChanged: requestPaint()
    onRelativeRangeChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
}

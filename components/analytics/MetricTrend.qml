import QtQuick
import qs.core

Item {
    id: root

    required property var samples
    required property string label
    required property string valueText
    property color lineColor: Theme.accent
    property real graphHeight: 52

    implicitHeight: 36 + graphHeight

    Text {
        x: 0
        y: 0
        text: root.label
        color: Theme.textSecondary
        font.family: Design.fontText
        font.pixelSize: Design.typeData
    }

    Text {
        anchors.right: parent.right
        y: 0
        text: root.valueText
        color: Theme.textPrimary
        font.family: Design.fontMono
        font.pixelSize: Design.typeBody
        font.weight: Font.DemiBold
    }

    Canvas {
        id: graph
        x: 0
        y: 32
        width: parent.width
        height: root.graphHeight
        renderTarget: Canvas.Image

        onPaint: {
            const context = getContext("2d");
            context.reset();
            context.strokeStyle = Theme.separatorStrong;
            context.lineWidth = 1;
            context.beginPath();
            context.moveTo(0, height - 1);
            context.lineTo(width, height - 1);
            context.stroke();
            if (!root.samples || root.samples.length < 2)
                return;
            const maximum = Math.max(1, ...root.samples.map(value => Number(value) || 0));
            context.strokeStyle = root.lineColor;
            context.lineWidth = 2;
            context.lineJoin = "round";
            context.beginPath();
            for (let index = 0; index < root.samples.length; ++index) {
                const x = index * width / Math.max(1, root.samples.length - 1);
                const y = height - 3 - Math.max(0, Number(root.samples[index]) || 0) / maximum * (height - 8);
                if (index === 0)
                    context.moveTo(x, y);
                else
                    context.lineTo(x, y);
            }
            context.stroke();
        }

        onWidthChanged: requestPaint()
    }

    onSamplesChanged: graph.requestPaint()
    onLineColorChanged: graph.requestPaint()
    onGraphHeightChanged: graph.requestPaint()
}

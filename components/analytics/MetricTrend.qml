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

    MetricSparkline {
        id: graph
        visible: root.graphHeight > 0
        x: 0
        y: 32
        width: parent.width
        height: root.graphHeight
        samples: root.samples
        lineColor: root.lineColor
    }
}

import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    required property var metrics
    property var metricKeys: []
    property real maximumValue: {
        let maximum = 0;
        for (let index = 0; index < metrics.length; ++index)
            maximum = Math.max(maximum, Math.max(0, Number(metrics[index].value ?? 0)));
        return maximum;
    }
    property string unit: ""
    property int barHeight: Design.space8
    property int labelColumnWidth: 88
    spacing: Design.space12

    function syncKeys() {
        const next = metrics.map(metric => String(metric.label || ""));
        if (next.length !== metricKeys.length || next.some((key, index) => key !== metricKeys[index]))
            metricKeys = next;
    }

    function metricFor(key) {
        return metrics.find(metric => String(metric.label || "") === key) || ({});
    }

    onMetricsChanged: syncKeys()
    Component.onCompleted: syncKeys()

    Repeater {
        model: root.metricKeys

        RowLayout {
            id: metricRow
            required property string modelData
            readonly property var metric: root.metricFor(modelData)
            Layout.fillWidth: true
            spacing: Design.space8

            Text {
                Layout.preferredWidth: root.labelColumnWidth
                Layout.minimumWidth: root.labelColumnWidth
                text: parent.modelData
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeData
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: root.barHeight
                radius: height / 2
                color: Theme.fillElevated

                Rectangle {
                    width: root.maximumValue > 0 ? parent.width * Math.max(0, Number(metricRow.metric.value ?? 0)) / root.maximumValue : 0
                    height: parent.height
                    radius: height / 2
                    color: metricRow.metric.color ?? Theme.accent

                    Behavior on width {
                        enabled: !Design.reducedMotion
                        NumberAnimation {
                            duration: Design.motionControlDuration
                            easing.type: Design.motionStandardEasing
                        }
                    }
                }
            }

            Text {
                Layout.preferredWidth: 56
                horizontalAlignment: Text.AlignRight
                text: Number(metricRow.metric.value ?? 0).toFixed(0) + root.unit
                color: Theme.textSecondary
                font.family: Design.fontMono
                font.pixelSize: Design.typeData
            }
        }
    }
}

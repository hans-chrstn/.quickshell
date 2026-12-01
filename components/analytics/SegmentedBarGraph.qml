import QtQuick
import QtQuick.Layouts
import qs.core

Item {
    id: root

    required property var segments
    property string title: ""
    property string valueText: ""
    property bool showLegend: true
    property int barHeight: 8
    property int segmentSpacing: 2

    readonly property real totalValue: {
        let total = 0;
        for (let index = 0; index < segments.length; ++index)
            total += Math.max(0, Number(segments[index].value ?? 0));
        return total;
    }

    implicitHeight: header.implicitHeight + Design.space8 + barHeight + (showLegend ? Design.space8 + legend.implicitHeight : 0)

    ColumnLayout {
        anchors.fill: parent
        spacing: Design.space8

        RowLayout {
            id: header
            Layout.fillWidth: true
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: root.title
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeData
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Text {
                text: root.valueText
                visible: text.length > 0
                color: Theme.textSecondary
                font.family: Design.fontMono
                font.pixelSize: Design.typeData
            }
        }

        Rectangle {
            id: track
            Layout.fillWidth: true
            Layout.preferredHeight: root.barHeight
            radius: height / 2
            color: Theme.fillElevated

            Row {
                anchors.fill: parent
                spacing: root.segmentSpacing

                Repeater {
                    model: root.segments

                    Rectangle {
                        required property var modelData
                        readonly property real normalizedValue: Math.max(0, Number(modelData.value ?? 0))
                        width: root.totalValue > 0 ? Math.max(0, (track.width - root.segmentSpacing * Math.max(0, root.segments.length - 1)) * normalizedValue / root.totalValue) : 0
                        height: track.height
                        radius: height / 2
                        color: modelData.color ?? Theme.textSecondary
                        visible: normalizedValue > 0

                        Behavior on width {
                            enabled: !Design.reducedMotion
                            NumberAnimation {
                                duration: Design.motionControlDuration
                                easing.type: Design.motionStandardEasing
                            }
                        }
                    }
                }
            }
        }

        RowLayout {
            id: legend
            Layout.fillWidth: true
            visible: root.showLegend
            spacing: Design.space12

            Repeater {
                model: root.segments

                RowLayout {
                    required property var modelData
                    spacing: Design.space4

                    Rectangle {
                        Layout.preferredWidth: Design.space8
                        Layout.preferredHeight: Design.space8
                        radius: Design.space4
                        color: modelData.color ?? Theme.textSecondary
                    }

                    Text {
                        text: (modelData.label ?? "") + " " + (modelData.value ?? 0)
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeData
                    }
                }
            }

            Item {
                Layout.fillWidth: true
            }
        }
    }
}

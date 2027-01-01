import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.components.analytics
import qs.components.scrolling
import qs.core
import qs.services.analytics
import qs.services.config
import "../../components" as LocalComponents

Item {
    id: root

    Component.onCompleted: SystemMetricsService.acquire()
    Component.onDestruction: SystemMetricsService.release()

    Flickable {
        id: scroll
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: MinimalScrollBar {}
        SmoothScrollBehavior {
            target: scroll
        }

        ColumnLayout {
            id: content
            width: scroll.width - Design.space8
            spacing: Design.space12

            SettingSection {
                Layout.fillWidth: true
                heading: "Overlay text"
                sectionContent: ColumnLayout {
                    spacing: Design.space12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Design.space16

                        ColumnLayout {
                            spacing: Design.space8

                            LocalComponents.ColorWheelPicker {
                                Layout.preferredWidth: implicitWidth
                                value: ConfigService.performanceOverlayTextColor || Theme.textPrimary.toString()
                                showOpacity: false
                                onColorEdited: hex => PerformanceOverlayService.setTextColor(hex)
                            }

                            SettingButton {
                                label: "Theme color"
                                visible: ConfigService.performanceOverlayTextColor.length > 0
                                onClicked: PerformanceOverlayService.setTextColor("")
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: PerformanceOverlayService.mode === "trends" ? 144 : 104
                            radius: Design.radiusGrouped
                            color: Qt.rgba(Theme.performanceOverlayBackdropBase.r, Theme.performanceOverlayBackdropBase.g, Theme.performanceOverlayBackdropBase.b, PerformanceOverlayService.backdropOpacity)
                            border.width: 1
                            border.color: Theme.separatorQuiet

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Design.space12
                                spacing: Design.space4

                                Repeater {
                                    model: ["cpu", "memory"]

                                    ColumnLayout {
                                        id: previewMetric
                                        required property string modelData
                                        Layout.fillWidth: true
                                        spacing: Design.space2

                                        RowLayout {
                                            Layout.fillWidth: true

                                            Text {
                                                Layout.fillWidth: true
                                                text: PerformanceOverlayService.metricLabel(previewMetric.modelData)
                                                color: PerformanceOverlayService.textColor
                                                font.family: Design.fontText
                                                font.pixelSize: Math.round(Design.typeLabel * PerformanceOverlayService.textScale)
                                                style: PerformanceOverlayService.textOutline ? Text.Outline : Text.Normal
                                                styleColor: previewOutlineColor
                                            }

                                            Text {
                                                text: previewMetric.modelData === "cpu" ? SystemMetricsService.cpuPercent >= 0 ? SystemMetricsService.cpuPercent.toFixed(1) + "%" : "—" : PerformanceOverlayService.formatMemory(SystemMetricsService.memoryUsedKiB)
                                                color: PerformanceOverlayService.textColor
                                                font.family: Design.fontMono
                                                font.pixelSize: Math.round(Design.typeBody * PerformanceOverlayService.textScale)
                                                font.weight: PerformanceOverlayService.textBold ? Font.DemiBold : Font.Normal
                                                style: PerformanceOverlayService.textOutline ? Text.Outline : Text.Normal
                                                styleColor: previewOutlineColor
                                            }
                                        }

                                        MetricSparkline {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 16
                                            visible: PerformanceOverlayService.mode === "trends"
                                            samples: previewMetric.modelData === "cpu" ? SystemMetricsService.cpuHistory : SystemMetricsService.memoryHistory
                                            lineColor: previewMetric.modelData === "memory" ? Theme.textSecondary : Theme.accent
                                            showBaseline: false
                                            relativeRange: true
                                        }
                                    }
                                }
                            }
                        }
                    }

                    SettingSlider {
                        Layout.fillWidth: true
                        title: "Text size"
                        description: ""
                        value: PerformanceOverlayService.textScale * 100
                        from: 80
                        to: 160
                        stepSize: 5
                        unit: "%"
                        onValueEdited: value => PerformanceOverlayService.setTextScale(value / 100)
                    }

                    SettingChoiceRow {
                        Layout.fillWidth: true
                        title: "Number weight"
                        choices: ["regular", "bold"]
                        value: ConfigService.performanceOverlayTextWeight
                        choiceWidth: 88
                        formatChoice: value => value === "bold" ? "Bold" : "Regular"
                        onChoiceSelected: value => PerformanceOverlayService.setTextWeight(value)
                    }

                    SettingToggle {
                        Layout.fillWidth: true
                        title: "Text outline"
                        description: "Keep numbers legible over bright scenes"
                        checked: PerformanceOverlayService.textOutline
                        onToggled: value => PerformanceOverlayService.setTextOutline(value)
                    }
                }
            }

            SettingSection {
                Layout.fillWidth: true
                heading: "Backdrop"
                sectionContent: ColumnLayout {
                    spacing: Design.space8

                    SettingSlider {
                        Layout.fillWidth: true
                        title: "Backdrop strength"
                        description: "Higher values separate text from the scene"
                        value: PerformanceOverlayService.backdropOpacity * 100
                        from: 0
                        to: 60
                        stepSize: 5
                        unit: "%"
                        onValueEdited: value => PerformanceOverlayService.setBackdropOpacity(value / 100)
                    }

                    SettingToggle {
                        Layout.fillWidth: true
                        title: "Blend when idle"
                        description: "Show a stronger backdrop while hovered"
                        checked: PerformanceOverlayService.fadeWhenIdle
                        onToggled: value => PerformanceOverlayService.setFadeWhenIdle(value)
                    }

                    SettingSlider {
                        Layout.fillWidth: true
                        visible: PerformanceOverlayService.fadeWhenIdle
                        title: "Idle delay"
                        description: ""
                        value: PerformanceOverlayService.idleDelayMs / 1000
                        from: 2
                        to: 15
                        stepSize: 1
                        unit: "s"
                        onValueEdited: value => PerformanceOverlayService.setIdleDelay(value * 1000)
                    }
                }
            }
        }
    }

    readonly property color previewOutlineColor: PerformanceOverlayService.textColor.r + PerformanceOverlayService.textColor.g + PerformanceOverlayService.textColor.b > 1.5 ? Theme.surfaceDepthEdge : Theme.textPrimary
}

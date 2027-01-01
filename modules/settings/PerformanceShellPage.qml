import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.components.analytics
import qs.components.scrolling
import qs.core
import qs.services.analytics

Item {
    id: root

    readonly property var metrics: PerformanceAnalyticsService.snapshot()

    Component.onCompleted: PerformanceAnalyticsService.acquire()
    Component.onDestruction: PerformanceAnalyticsService.release()

    Flickable {
        id: performanceScroll
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        SmoothScrollBehavior {
            target: performanceScroll
        }
        ScrollEdgeFeedback {
            target: performanceScroll
        }
        ScrollBar.vertical: MinimalScrollBar {}

        ColumnLayout {
            id: content
            width: performanceScroll.width - 8
            spacing: Design.space16

            RowLayout {
                Layout.fillWidth: true

                Text {
                    Layout.fillWidth: true
                    text: root.metrics.available ? "Shell resources" : "Metrics unavailable"
                    color: root.metrics.available ? Theme.textPrimary : Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    font.weight: Font.DemiBold
                }

                ProgressGlyph {
                    visible: !root.metrics.available && root.metrics.sampling
                    running: visible
                    Layout.preferredWidth: Design.space16
                    Layout.preferredHeight: Design.space16
                    accessibleName: "Reading shell resources"
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Design.space8

                Text {
                    text: root.memoryText(root.metrics.rssKiB)
                    color: Theme.textPrimary
                    font.family: Design.fontMono
                    font.pixelSize: Design.typeDisplay
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.fillWidth: true
                    text: "resident memory"
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                }
            }

            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 172

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Design.space4
                    spacing: Design.space12

                    Text {
                        text: "Memory breakdown"
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        font.weight: Font.DemiBold
                    }

                    MetricBarGraph {
                        Layout.fillWidth: true
                        metrics: [
                            {
                                label: "Anonymous",
                                value: root.toMiB(root.metrics.anonymousKiB),
                                color: Theme.textSecondary
                            },
                            {
                                label: "Private",
                                value: root.toMiB(root.metrics.privateKiB),
                                color: Theme.accent
                            },
                            {
                                label: "PSS",
                                value: root.toMiB(root.metrics.pssKiB),
                                color: Theme.textSecondary
                            },
                            {
                                label: "RSS",
                                value: root.toMiB(root.metrics.rssKiB),
                                color: Theme.textSecondary
                            }
                        ]
                        unit: "M"
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Design.space20

                Text {
                    text: "CPU " + (root.metrics.cpuPercent >= 0 ? root.metrics.cpuPercent.toFixed(1) + "%" : "…")
                    color: Theme.textSecondary
                    font.family: Design.fontMono
                    font.pixelSize: Design.typeData
                }

                Text {
                    text: root.metrics.threads + " threads"
                    color: Theme.textSecondary
                    font.family: Design.fontMono
                    font.pixelSize: Design.typeData
                }

                Text {
                    text: root.metrics.screenCount + " displays"
                    color: Theme.textSecondary
                    font.family: Design.fontMono
                    font.pixelSize: Design.typeData
                }

                Text {
                    text: root.durationText(root.metrics.processUptimeSeconds) + " uptime"
                    color: Theme.textSecondary
                    font.family: Design.fontMono
                    font.pixelSize: Design.typeData
                }
            }

            Text {
                Layout.fillWidth: true
                visible: !root.metrics.available
                text: root.metrics.error
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeData
                wrapMode: Text.Wrap
            }

            Text {
                Layout.fillWidth: true
                text: "RSS includes shared memory. PSS apportions it across processes."
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeData
                wrapMode: Text.Wrap
            }
        }
    }

    function toMiB(kibibytes) {
        return Math.max(0, Number(kibibytes) || 0) / 1024;
    }

    function memoryText(kibibytes) {
        if (!metrics.available)
            return "—";
        return toMiB(kibibytes).toFixed(0) + " MiB";
    }

    function durationText(seconds) {
        const total = Math.max(0, Math.floor(Number(seconds) || 0));
        if (total >= 3600)
            return Math.floor(total / 3600) + "h";
        if (total >= 60)
            return Math.floor(total / 60) + "m";
        return total + "s";
    }
}

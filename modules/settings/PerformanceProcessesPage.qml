import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.components.analytics
import qs.components.input
import qs.components.scrolling
import qs.core
import qs.services.analytics

Item {
    id: root

    readonly property var selected: ProcessAnalyticsService.selectedProcess

    Component.onCompleted: {
        ProcessAnalyticsService.acquire();
        SystemMetricsService.acquire();
    }
    Component.onDestruction: {
        ProcessAnalyticsService.release();
        SystemMetricsService.release();
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Design.space12

        SettingSection {
            Layout.fillWidth: true
            heading: "System"
            sectionContent: RowLayout {
                spacing: Design.space12

                MetricTrend {
                    Layout.fillWidth: true
                    graphHeight: 36
                    samples: SystemMetricsService.cpuHistory
                    label: "CPU"
                    valueText: SystemMetricsService.cpuPercent >= 0 ? SystemMetricsService.cpuPercent.toFixed(1) + "%" : "—"
                }

                MetricTrend {
                    Layout.fillWidth: true
                    graphHeight: 36
                    samples: SystemMetricsService.memoryHistory
                    label: "Memory"
                    valueText: SystemMetricsService.available ? (SystemMetricsService.memoryUsedKiB / 1048576).toFixed(1) + " GiB" : "—"
                    lineColor: Theme.textSecondary
                }
            }
        }

        SettingSection {
            Layout.fillWidth: true
            heading: "Selected process"
            sectionContent: ColumnLayout {
                spacing: Design.space8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Design.space8

                    Text {
                        Layout.fillWidth: true
                        text: root.selected?.name || (ProcessAnalyticsService.available ? "Process ended" : "Reading processes")
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        text: root.selected ? "PID " + root.selected.pid : ""
                        color: Theme.textSecondary
                        font.family: Design.fontMono
                        font.pixelSize: Design.typeData
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Design.space12

                    MetricTrend {
                        Layout.fillWidth: true
                        graphHeight: 36
                        samples: ProcessAnalyticsService.cpuHistory
                        label: "CPU"
                        valueText: root.selected ? root.selected.cpuPercent.toFixed(1) + "%" : "—"
                    }

                    MetricTrend {
                        Layout.fillWidth: true
                        graphHeight: 36
                        samples: ProcessAnalyticsService.memoryHistory
                        label: "Memory"
                        valueText: root.selected ? (root.selected.rssKiB / 1024).toFixed(0) + " MiB" : "—"
                        lineColor: Theme.textSecondary
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space12

            DecoratedTextField {
                Layout.fillWidth: true
                Layout.preferredHeight: 42
                leadingGlyph: "search"
                placeholderText: "Find process or PID"
                text: ProcessAnalyticsService.query
                onTextChanged: ProcessAnalyticsService.query = text
            }

            SegmentedPageBar {
                Layout.preferredWidth: 168
                Layout.preferredHeight: 42
                controlHeight: 42
                labelPixelSize: Design.typeData
                pages: [
                    {
                        id: "cpu",
                        label: "CPU"
                    },
                    {
                        id: "memory",
                        label: "Memory"
                    }
                ]
                currentPage: ProcessAnalyticsService.sortMode
                onPageSelected: pageId => ProcessAnalyticsService.setSortMode(pageId)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space8

            Text {
                Layout.fillWidth: true
                text: ProcessAnalyticsService.available ? ProcessAnalyticsService.records.length + " processes" : ProcessAnalyticsService.error || "Reading…"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeData
            }

            Text {
                text: "CPU"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeData
                Layout.preferredWidth: 74
                horizontalAlignment: Text.AlignRight
            }

            Text {
                text: "Memory"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeData
                Layout.preferredWidth: 82
                horizontalAlignment: Text.AlignRight
            }
        }

        ListView {
            id: processList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Design.space4
            model: ProcessAnalyticsService.visibleRows
            boundsBehavior: Flickable.StopAtBounds
            reuseItems: true
            cacheBuffer: height

            SmoothScrollBehavior {
                target: processList
            }
            ScrollBar.vertical: MinimalScrollBar {}

            delegate: HighlightableSurface {
                id: processRow
                required property var modelData
                width: processList.width - Design.space8
                height: 48
                selected: modelData.pid === ProcessAnalyticsService.selectedPid
                baseColor: "transparent"
                cornerRadius: Design.radiusControl
                accessibleName: modelData.name + ", process " + modelData.pid + ", CPU " + modelData.cpuPercent.toFixed(1) + " percent, memory " + (modelData.rssKiB / 1024).toFixed(0) + " MiB"
                onSurfaceActivated: ProcessAnalyticsService.selectProcess(modelData.pid)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Design.space12
                    anchors.rightMargin: Design.space12
                    spacing: Design.space8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text: processRow.modelData.name
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            elide: Text.ElideRight
                        }

                        Text {
                            text: processRow.modelData.pid
                            color: Theme.textSecondary
                            font.family: Design.fontMono
                            font.pixelSize: Design.typeLabel
                        }
                    }

                    Text {
                        Layout.preferredWidth: 74
                        text: processRow.modelData.cpuPercent.toFixed(1) + "%"
                        color: Theme.textSecondary
                        font.family: Design.fontMono
                        font.pixelSize: Design.typeData
                        horizontalAlignment: Text.AlignRight
                    }

                    Text {
                        Layout.preferredWidth: 82
                        text: (processRow.modelData.rssKiB / 1024).toFixed(0) + " MiB"
                        color: Theme.textSecondary
                        font.family: Design.fontMono
                        font.pixelSize: Design.typeData
                        horizontalAlignment: Text.AlignRight
                    }
                }
            }
        }
    }
}

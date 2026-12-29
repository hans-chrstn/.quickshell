import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.components.menus
import qs.components.scrolling
import qs.core
import qs.services.analytics
import qs.services.windows
import "../../services/windows/AppChoiceModel.js" as AppChoiceModel

Item {
    id: root

    readonly property var appChoices: AppChoiceModel.runningApps(WindowService.windows, 24)

    Component.onCompleted: WindowService.refresh()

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
                heading: "Overlay"
                sectionContent: ColumnLayout {
                    spacing: Design.space8

                    SettingToggle {
                        Layout.fillWidth: true
                        title: "Show overlay"
                        description: ""
                        checked: PerformanceOverlayService.enabled
                        onToggled: value => PerformanceOverlayService.setEnabled(value)
                    }

                    SettingChoiceRow {
                        Layout.fillWidth: true
                        title: "View"
                        choices: ["summary", "trends"]
                        value: PerformanceOverlayService.mode
                        choiceWidth: 84
                        formatChoice: value => value === "summary" ? "Numbers" : "Graphs"
                        onChoiceSelected: value => PerformanceOverlayService.setMode(value)
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Design.space8

                        Text {
                            Layout.fillWidth: true
                            text: "Display"
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }

                        SettingDropdownButton {
                            id: displayButton
                            label: PerformanceOverlayService.screenName
                            onClicked: displayMenu.openFor(displayButton, 0, displayButton.height + Design.space4)
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Design.space8

                        Text {
                            Layout.fillWidth: true
                            text: "Target"
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }

                        SettingDropdownButton {
                            id: targetButton
                            label: PerformanceOverlayService.targetAppId || "System"
                            icon: PerformanceOverlayService.targetAppId
                            onClicked: {
                                WindowService.refresh();
                                targetMenu.openFor(targetButton, 0, targetButton.height + Design.space4);
                            }
                        }
                    }
                }
            }

            SettingSection {
                Layout.fillWidth: true
                heading: "Metrics"
                sectionContent: ColumnLayout {
                    spacing: Design.space4

                    SettingToggle {
                        Layout.fillWidth: true
                        title: "CPU"
                        description: ""
                        checked: PerformanceOverlayService.showCpu
                        enabled: !checked || PerformanceOverlayService.metricRows.length > 1
                        onToggled: value => PerformanceOverlayService.setMetricVisible("cpu", value)
                    }

                    SettingToggle {
                        Layout.fillWidth: true
                        title: "Memory"
                        description: ""
                        checked: PerformanceOverlayService.showMemory
                        enabled: !checked || PerformanceOverlayService.metricRows.length > 1
                        onToggled: value => PerformanceOverlayService.setMetricVisible("memory", value)
                    }

                    SettingToggle {
                        Layout.fillWidth: true
                        title: "Shell FPS"
                        description: "Quickshell frames, not the selected app"
                        checked: PerformanceOverlayService.showShellFps
                        enabled: !checked || PerformanceOverlayService.metricRows.length > 1
                        onToggled: value => PerformanceOverlayService.setMetricVisible("shell-fps", value)
                    }

                    SettingToggle {
                        Layout.fillWidth: true
                        title: "Shell frame time"
                        description: "Quickshell render interval"
                        checked: PerformanceOverlayService.showFrameTime
                        enabled: !checked || PerformanceOverlayService.metricRows.length > 1
                        onToggled: value => PerformanceOverlayService.setMetricVisible("frame-time", value)
                    }

                    SettingToggle {
                        Layout.fillWidth: true
                        visible: PerformanceOverlayService.targetAppId.length > 0
                        title: "System reference"
                        description: "CPU and memory beneath the app metrics"
                        checked: PerformanceOverlayService.showSystemReference
                        onToggled: value => PerformanceOverlayService.setSystemReferenceVisible(value)
                    }
                }
            }

            SettingSection {
                Layout.fillWidth: true
                heading: "Size and update"
                sectionContent: ColumnLayout {
                    spacing: Design.space8

                    SettingSlider {
                        Layout.fillWidth: true
                        title: "Width"
                        description: ""
                        value: PerformanceOverlayService.widthPixels
                        from: 240
                        to: 520
                        stepSize: 4
                        unit: "px"
                        onValueEdited: value => PerformanceOverlayService.setWidth(value)
                    }

                    SettingSlider {
                        Layout.fillWidth: true
                        visible: PerformanceOverlayService.mode === "trends"
                        title: "Graph height"
                        description: ""
                        value: PerformanceOverlayService.graphHeight
                        from: 40
                        to: 120
                        stepSize: 4
                        unit: "px"
                        onValueEdited: value => PerformanceOverlayService.setGraphHeight(value)
                    }

                    SettingSlider {
                        Layout.fillWidth: true
                        title: "Update interval"
                        description: ""
                        value: PerformanceOverlayService.sampleIntervalMs / 1000
                        from: 1
                        to: 10
                        stepSize: 1
                        unit: "s"
                        onValueEdited: value => PerformanceOverlayService.setSampleInterval(value * 1000)
                    }
                }
            }

            SettingSection {
                Layout.fillWidth: true
                heading: "Position"
                sectionContent: ColumnLayout {
                    spacing: Design.space8

                    SettingToggle {
                        Layout.fillWidth: true
                        title: "Lock position"
                        description: ""
                        checked: PerformanceOverlayService.positionLocked
                        onToggled: value => PerformanceOverlayService.setPositionLocked(value)
                    }

                    SettingSlider {
                        Layout.fillWidth: true
                        enabled: !PerformanceOverlayService.positionLocked
                        title: "Horizontal"
                        description: ""
                        value: PerformanceOverlayService.positionX * 100
                        from: 0
                        to: 100
                        stepSize: 1
                        unit: "%"
                        onValueEdited: value => PerformanceOverlayService.setPosition(value / 100, PerformanceOverlayService.positionY)
                    }

                    SettingSlider {
                        Layout.fillWidth: true
                        enabled: !PerformanceOverlayService.positionLocked
                        title: "Vertical"
                        description: ""
                        value: PerformanceOverlayService.positionY * 100
                        from: 0
                        to: 100
                        stepSize: 1
                        unit: "%"
                        onValueEdited: value => PerformanceOverlayService.setPosition(PerformanceOverlayService.positionX, value / 100)
                    }
                }
            }

            SettingSection {
                Layout.fillWidth: true
                heading: "Appearance"
                sectionContent: ColumnLayout {
                    spacing: Design.space8

                    SettingToggle {
                        Layout.fillWidth: true
                        title: "Blend when idle"
                        description: "Keep metrics visible while the glass recedes"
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

    ContextMenu {
        id: displayMenu
        actions: Quickshell.screens.map(screen => ({
                    id: screen.name,
                    label: screen.name,
                    glyph: "monitor",
                    selected: PerformanceOverlayService.screenName === screen.name
                }))
        onActionTriggered: id => PerformanceOverlayService.setScreen(id)
    }

    ContextMenu {
        id: targetMenu
        maxHeight: 400
        actions: [
            {
                id: "",
                label: "System",
                glyph: "monitor",
                selected: !PerformanceOverlayService.targetAppId
            }
        ].concat(root.appChoices.map(app => ({
                    id: app.id,
                    label: app.name,
                    subtitle: app.subtitle,
                    icon: app.icon,
                    selected: PerformanceOverlayService.targetAppId.toLowerCase() === app.id.toLowerCase()
                })))
        onActionTriggered: id => PerformanceOverlayService.setTargetApp(id)
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.components.scrolling
import qs.core
import qs.services.analytics
import qs.services.windows
import "../../services/launcher/LauncherIndex.js" as LauncherIndex

Item {
    id: root

    property string selectedAppId: PerformanceOverlayService.targetAppId.startsWith("pid:") ? "" : PerformanceOverlayService.targetAppId
    property string appQuery: ""
    readonly property var installedApps: LauncherIndex.catalog(DesktopEntries.applications.values)
    readonly property var appMatches: appQuery.trim().length > 0 ? LauncherIndex.search(installedApps, appQuery, 6) : []
    readonly property var selectedEntry: selectedAppId ? DesktopEntries.byId(selectedAppId) || DesktopEntries.heuristicLookup(selectedAppId) : null
    readonly property bool selectedAppRunning: selectedAppId.length > 0 && WindowService.windows.some(window => window.pid > 0 && (window.appId.toLowerCase() === selectedAppId.toLowerCase() || selectedEntry?.startupClass && window.appId.toLowerCase() === String(selectedEntry.startupClass).toLowerCase()))
    readonly property bool canStartApp: FrameMetricsLaunchService.available && Boolean(selectedEntry?.command?.length) && !selectedAppRunning
    property bool commandOpen: false
    property string actionError: ""
    property Item commandFieldRef: null

    IpcHandler {
        target: "frame-capture-settings"

        function command(): bool {
            root.commandOpen = true;
            Qt.callLater(() => root.commandFieldRef?.focusInput());
            return true;
        }

        function selectApp(appId: string): bool {
            const entry = DesktopEntries.byId(appId);
            if (!entry)
                return false;
            root.selectedAppId = entry.id;
            return true;
        }

        function status(): string {
            return JSON.stringify({
                selectedAppId: root.selectedAppId,
                selectedAppRunning: root.selectedAppRunning,
                canStartApp: root.canStartApp,
                commandOpen: root.commandOpen,
                searchResultCount: root.appMatches.length
            });
        }
    }

    function startApp() {
        actionError = PerformanceOverlayService.startMonitoredApplication(selectedEntry);
    }

    function startCommand() {
        actionError = PerformanceOverlayService.startMonitoredCommand(commandFieldRef?.currentText() || "");
        if (!actionError)
            commandOpen = false;
    }

    Component.onCompleted: WindowService.setFrameCaptureConsumer(true)
    Component.onDestruction: WindowService.setFrameCaptureConsumer(false)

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
                heading: "Frame capture"
                sectionContent: ColumnLayout {
                    spacing: Design.space8

                    Text {
                        Layout.fillWidth: true
                        text: "Start a Vulkan app here to measure its frames. Open apps cannot be attached."
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        wrapMode: Text.Wrap
                    }

                    SettingTextField {
                        Layout.fillWidth: true
                        title: "Find an app"
                        value: root.appQuery
                        placeholder: "Search installed apps"
                        onTextEdited: value => root.appQuery = value
                    }

                    Repeater {
                        model: root.appMatches

                        HighlightableSurface {
                            id: appResult
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.preferredHeight: 48
                            baseColor: "transparent"
                            cornerRadius: Design.radiusControl
                            accessibleName: "Select " + modelData.title
                            onSurfaceActivated: {
                                root.selectedAppId = modelData.id;
                                root.appQuery = "";
                                root.actionError = "";
                            }

                            AppIdentity {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.leftMargin: Design.space8
                                anchors.rightMargin: Design.space8
                                anchors.verticalCenter: parent.verticalCenter
                                title: appResult.modelData.title
                                subtitle: appResult.modelData.subtitle
                                icon: appResult.modelData.icon
                                iconSize: 22
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: Boolean(root.selectedEntry)
                        spacing: Design.space8

                        AppIdentity {
                            Layout.fillWidth: true
                            Layout.preferredHeight: implicitHeight
                            title: root.selectedEntry?.name || ""
                            icon: root.selectedEntry?.icon || ""
                            iconSize: 22
                        }

                        GlyphButton {
                            glyph: "close"
                            accessibleName: "Clear selected app"
                            onActivated: root.selectedAppId = ""
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: !FrameMetricsLaunchService.available || root.selectedAppRunning
                        text: !FrameMetricsLaunchService.available ? "Frame capture needs the updated Quickshell build" : "Close this app before capturing its next launch"
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeLabel
                        wrapMode: Text.Wrap
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Design.space8

                        SettingButton {
                            label: "Start with FPS"
                            enabled: root.canStartApp
                            onClicked: root.startApp()
                        }

                        SettingButton {
                            label: "Run a command"
                            enabled: FrameMetricsLaunchService.available
                            onClicked: {
                                root.commandOpen = !root.commandOpen;
                                root.actionError = "";
                                if (root.commandOpen)
                                    Qt.callLater(() => root.commandFieldRef?.focusInput());
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.commandOpen ? commandContent.implicitHeight : 0
                        clip: true

                        Behavior on Layout.preferredHeight {
                            SpatialSpring {
                                phase: root.commandOpen ? "enter" : "exit"
                            }
                        }

                        ColumnLayout {
                            id: commandContent
                            width: parent.width
                            spacing: Design.space8

                            SettingTextField {
                                id: commandField
                                Layout.fillWidth: true
                                title: "Command to start"
                                placeholder: "nix run /path/to/flake#app"
                                onSubmitted: root.startCommand()
                                Component.onCompleted: root.commandFieldRef = commandField
                                Component.onDestruction: if (root.commandFieldRef === commandField)
                                    root.commandFieldRef = null
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Item {
                                    Layout.fillWidth: true
                                }
                                SettingButton {
                                    label: "Cancel"
                                    onClicked: root.commandOpen = false
                                }
                                SettingButton {
                                    label: "Start capture"
                                    onClicked: root.startCommand()
                                }
                            }
                        }
                    }

                    ProgressGlyph {
                        visible: PerformanceOverlayService.pendingLaunchToken.length > 0 && !PerformanceOverlayService.launchMatched
                        running: visible
                        Layout.preferredWidth: Design.space16
                        Layout.preferredHeight: Design.space16
                        accessibleName: "Waiting for the app window"
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: root.actionError.length > 0 || PerformanceOverlayService.launchError.length > 0
                        text: root.actionError || PerformanceOverlayService.launchError
                        color: root.actionError ? Theme.danger : Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeLabel
                        wrapMode: Text.Wrap
                    }
                }
            }

            SettingSection {
                Layout.fillWidth: true
                heading: "Captured metrics"
                sectionContent: ColumnLayout {
                    spacing: Design.space4

                    SettingToggle {
                        Layout.fillWidth: true
                        title: "App FPS"
                        description: "Frames submitted each second"
                        checked: PerformanceOverlayService.showAppFps
                        enabled: !checked || PerformanceOverlayService.metricIds.length > 1
                        onToggled: value => PerformanceOverlayService.setMetricVisible("app-fps", value)
                    }

                    SettingToggle {
                        Layout.fillWidth: true
                        title: "Frame spacing"
                        description: "Time between Vulkan present calls"
                        checked: PerformanceOverlayService.showPresentInterval
                        enabled: !checked || PerformanceOverlayService.metricIds.length > 1
                        onToggled: value => PerformanceOverlayService.setMetricVisible("present-interval", value)
                    }
                }
            }
        }
    }
}

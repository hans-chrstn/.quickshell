import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.core
import qs.services.analytics

SettingPage {
    id: root

    property string currentView: "processes"

    IpcHandler {
        target: "performance-settings"

        function view(name: string): bool {
            if (["processes", "shell", "overlay", "frames", "style"].indexOf(name) < 0)
                return false;
            root.currentView = name;
            return true;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Design.space12

        SettingsHeader {
            title: "Performance"
        }

        SegmentedPageBar {
            Layout.fillWidth: true
            pages: [
                {
                    id: "processes",
                    label: "Processes"
                },
                {
                    id: "shell",
                    label: "Shell"
                },
                {
                    id: "overlay",
                    label: "Resources"
                },
                {
                    id: "frames",
                    label: "Frame capture"
                },
                {
                    id: "style",
                    label: "Style"
                }
            ]
            currentPage: root.currentView
            onPageSelected: pageId => root.currentView = pageId
        }

        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            asynchronous: true
            sourceComponent: root.currentView === "processes" ? processesPage : root.currentView === "shell" ? shellPage : root.currentView === "overlay" ? overlayPage : root.currentView === "frames" ? framesPage : stylePage
        }
    }

    Component {
        id: processesPage
        PerformanceProcessesPage {}
    }

    Component {
        id: shellPage
        PerformanceShellPage {}
    }

    Component {
        id: overlayPage
        PerformanceOverlaySettingsPage {}
    }

    Component {
        id: framesPage
        FrameCaptureSettingsPage {}
    }

    Component {
        id: stylePage
        PerformanceOverlayStylePage {}
    }
}

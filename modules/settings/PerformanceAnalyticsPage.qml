import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core

SettingPage {
    id: root

    property string currentView: "processes"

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
                    label: "Quickshell"
                }
            ]
            currentPage: root.currentView
            onPageSelected: pageId => root.currentView = pageId
        }

        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            asynchronous: true
            sourceComponent: root.currentView === "processes" ? processesPage : shellPage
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
}

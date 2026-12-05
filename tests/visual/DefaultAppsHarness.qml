import QtQuick
import Quickshell
import qs.components
import qs.core
import qs.modules.settings
import qs.services.settings

ShellRoot {
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    Component.onCompleted: SettingsService.openCategory("default_apps", "DP-1")

    Timer {
        running: Quickshell.env("QS_DEFAULT_APPS_PREVIEW_MENU") === "1"
        interval: 1400
        onTriggered: defaultAppsPage.openChoices("text/plain", defaultAppsPage)
    }

    PanelWindow {
        screen: targetScreen
        anchors.top: true
        anchors.right: true
        implicitWidth: 650
        implicitHeight: 620
        color: "transparent"

        GlassCard {
            anchors.fill: parent
            cornerRadius: Design.radiusPanel
        }

        DefaultAppsPage {
            id: defaultAppsPage
            anchors.fill: parent
            anchors.margins: Design.space24
        }
    }
}

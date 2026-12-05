import QtQuick
import Quickshell
import qs.panels
import qs.services.settings

ShellRoot {
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    Component.onCompleted: SettingsService.openCategory("default_apps", "DP-1")

    RightRailWindow {
        screen: targetScreen
    }
}

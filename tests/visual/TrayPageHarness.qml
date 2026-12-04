import QtQuick
import Quickshell
import qs.components
import qs.controlcenter
import qs.core

ShellRoot {
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    QtObject {
        id: musicApp
        property string title: "Music player"
        property string tooltipDescription: "Playing from your library"
        property string icon: ""
        property int status: 1
        property bool hasMenu: false
        property bool onlyMenu: false
        function activate() {
        }
    }

    QtObject {
        id: syncApp
        property string title: "File sync"
        property string tooltipDescription: "Needs attention"
        property string icon: ""
        property int status: 2
        property bool hasMenu: false
        property bool onlyMenu: false
        function activate() {
        }
    }

    QtObject {
        id: cloudApp
        property string title: "Cloud storage"
        property string tooltipDescription: "Files are up to date"
        property string icon: ""
        property int status: 0
        property bool hasMenu: false
        property bool onlyMenu: false
        function activate() {
        }
    }

    PanelWindow {
        screen: targetScreen
        anchors.top: true
        anchors.right: true
        margins.top: 100
        margins.right: 80
        implicitWidth: 440
        implicitHeight: 400
        color: "transparent"
        aboveWindows: true

        GlassCard {
            anchors.fill: parent
            cornerRadius: Design.radiusWorkspace

            ControlCenterTrayPage {
                anchors.fill: parent
                trayItems: [musicApp, syncApp, cloudApp]
            }
        }
    }
}

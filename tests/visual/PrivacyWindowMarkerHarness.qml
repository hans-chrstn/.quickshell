import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.core

ShellRoot {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    PanelWindow {
        screen: root.targetScreen
        visible: root.targetScreen !== null
        anchors.top: true
        anchors.right: true
        implicitWidth: 430
        implicitHeight: 280
        color: "transparent"
        exclusiveZone: 0
        focusable: false
        aboveWindows: true
        WlrLayershell.exclusionMode: ExclusionMode.Ignore
        mask: Region {
            item: inputParkingTarget
        }

        Item {
            id: inputParkingTarget
            width: 0
            height: 0
        }

        GlassCard {
            anchors.fill: parent
            cornerRadius: Design.radiusPanel
        }

        Rectangle {
            x: 32
            y: 40
            width: 360
            height: 200
            radius: Design.radiusControl
            color: Theme.fillSubtle
            border.color: Theme.separator

            PrivacyWindowMarker {
                x: parent.width - 56
                y: 8
                kind: "camera"
            }

            PrivacyWindowMarker {
                x: parent.width - 30
                y: 8
                kind: "microphone"
            }
        }
    }
}

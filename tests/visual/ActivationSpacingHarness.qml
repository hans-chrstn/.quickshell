import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core

ShellRoot {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    PanelWindow {
        screen: root.targetScreen
        visible: root.targetScreen !== null
        anchors.top: true
        anchors.left: true
        anchors.right: true
        implicitHeight: 32
        color: "transparent"
        exclusiveZone: Design.windowEdgeReserve

        mask: Region {
            Region {
                item: topTrigger
            }
        }

        Item {
            id: topTrigger
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: 320
            height: Design.triggerHeight
        }
    }

    PanelWindow {
        screen: root.targetScreen
        visible: root.targetScreen !== null
        anchors.top: true
        anchors.bottom: true
        anchors.right: true
        implicitWidth: 32
        color: "transparent"
        exclusiveZone: Design.windowEdgeReserve

        mask: Region {
            Region {
                item: rightTrigger
            }
        }

        Item {
            id: rightTrigger
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Design.controlRailEdgeWidth
            height: 420
        }
    }

    PanelWindow {
        screen: root.targetScreen
        visible: root.targetScreen !== null
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        implicitWidth: 1
        color: "transparent"
        exclusiveZone: Design.windowEdgeReserve
        mask: Region {}
    }

    PanelWindow {
        screen: root.targetScreen
        visible: root.targetScreen !== null
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        implicitHeight: 1
        color: "transparent"
        exclusiveZone: Design.windowEdgeReserve
        mask: Region {}
    }
}

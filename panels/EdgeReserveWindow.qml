import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core

PanelWindow {
    required property var variantScreen
    required property string edge

    screen: variantScreen
    anchors.top: edge === "left"
    anchors.bottom: true
    anchors.left: true
    anchors.right: edge === "bottom"
    implicitWidth: 1
    implicitHeight: 1
    color: "transparent"
    exclusiveZone: Design.windowEdgeReserve
    mask: Region {}
}

import QtQuick
import qs.core

Item {
    id: root

    required property var rectangle
    required property real strength
    required property int duration
    property bool active: false
    readonly property real leftEdge: Math.max(0, rectangle?.x || 0)
    readonly property real topEdge: Math.max(0, rectangle?.y || 0)
    readonly property real rightEdge: Math.min(width, leftEdge + (rectangle?.width || 0))
    readonly property real bottomEdge: Math.min(height, topEdge + (rectangle?.height || 0))

    visible: active && Boolean(rectangle)
    opacity: Design.reducedMotion ? 0.7 : 0

    SequentialAnimation on opacity {
        running: root.active && !Design.reducedMotion
        NumberAnimation {
            from: 0
            to: 1
            duration: Math.round(root.duration * 0.22)
            easing.type: Easing.OutCubic
        }
        PauseAnimation {
            duration: Math.round(root.duration * 0.27)
        }
        NumberAnimation {
            to: 0
            duration: Math.round(root.duration * 0.51)
            easing.type: Easing.InCubic
        }
    }

    Rectangle {
        width: parent.width
        height: root.topEdge
        color: Theme.alpha(Theme.shadow, root.strength)
    }

    Rectangle {
        y: root.topEdge
        width: root.leftEdge
        height: Math.max(0, root.bottomEdge - root.topEdge)
        color: Theme.alpha(Theme.shadow, root.strength)
    }

    Rectangle {
        x: root.rightEdge
        y: root.topEdge
        width: Math.max(0, parent.width - root.rightEdge)
        height: Math.max(0, root.bottomEdge - root.topEdge)
        color: Theme.alpha(Theme.shadow, root.strength)
    }

    Rectangle {
        y: root.bottomEdge
        width: parent.width
        height: Math.max(0, parent.height - root.bottomEdge)
        color: Theme.alpha(Theme.shadow, root.strength)
    }
}

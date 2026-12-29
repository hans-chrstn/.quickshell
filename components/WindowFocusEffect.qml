import QtQuick
import qs.core

Item {
    id: root

    required property var effect
    property bool active: false
    readonly property string kind: effect?.kind || "reveal"
    readonly property int duration: Design.reducedMotion ? 500 : Math.max(350, Number(effect?.duration) || Design.windowFocusCueDuration)
    readonly property int strokeWidth: Math.max(1, Number(effect?.outline) || 2)
    readonly property real washStrength: Math.max(0, Math.min(0.35, Number(effect?.wash) || 0))
    readonly property color washTint: effect?.washColor ? Qt.color(effect.washColor) : Theme.windowFocusWashTint
    readonly property real outlineOpacity: Math.max(0, Math.min(1, Number(effect?.outlineOpacity ?? 1)))
    readonly property color outlineTint: Theme.alpha(effect?.outlineColor ? Qt.color(effect.outlineColor) : Theme.accent, outlineOpacity)
    readonly property real spread: Math.max(0, Math.min(0.04, Number(effect?.spread) || 0))
    property real traceProgress: 0
    property real sweepProgress: 0
    property real swayProgress: 0

    visible: active
    clip: true
    opacity: Design.reducedMotion ? 0.92 : 0

    SequentialAnimation on opacity {
        running: root.active && !Design.reducedMotion
        NumberAnimation {
            from: 0
            to: 1
            duration: Math.round(root.duration * 0.20)
            easing.type: Easing.OutCubic
        }
        PauseAnimation {
            duration: Math.round(root.duration * 0.27)
        }
        NumberAnimation {
            to: 0
            duration: Math.round(root.duration * 0.53)
            easing.type: Easing.InCubic
        }
    }

    Item {
        id: frame
        anchors.fill: parent
        scale: Design.reducedMotion ? 1 : 1 - root.spread
        clip: true

        Rectangle {
            visible: root.kind === "sweep"
            width: parent.width * (Design.reducedMotion ? 1 : root.sweepProgress)
            height: parent.height
            color: Theme.alpha(root.washTint, Math.max(root.washStrength, 0.18))
        }

        Rectangle {
            visible: root.kind === "sway"
            anchors.fill: parent
            color: Theme.alpha(root.washTint, Math.max(root.washStrength, 0.12) * 0.55)
        }

        Rectangle {
            visible: root.kind === "sway" && !Design.reducedMotion
            x: -width + root.swayProgress * (parent.width + width)
            y: -parent.height * 0.08
            width: parent.width * 0.32
            height: parent.height * 1.16
            rotation: -8 + root.swayProgress * 16
            color: Theme.alpha(root.washTint, Math.max(root.washStrength, 0.18))
        }

        NumberAnimation on scale {
            running: root.active && !Design.reducedMotion && root.spread > 0
            from: 1 - root.spread
            to: 1
            duration: Math.round(root.duration * 0.48)
            easing.type: Easing.OutCubic
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: root.strokeWidth + 2
            radius: Math.max(0, Design.radiusControl - root.strokeWidth - 2)
            color: Theme.alpha(root.washTint, root.washStrength)
            visible: root.washStrength > 0 && root.kind !== "sweep" && root.kind !== "sway"
            opacity: Design.reducedMotion ? 0.45 : 0

            SequentialAnimation on opacity {
                running: root.active && root.washStrength > 0 && !Design.reducedMotion
                NumberAnimation {
                    from: 0
                    to: 1
                    duration: Math.round(root.duration * 0.16)
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    to: 0
                    duration: Math.round(root.duration * 0.62)
                    easing.type: Easing.OutCubic
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: root.kind !== "trace" && root.kind !== "sweep" && root.kind !== "sway" && root.outlineOpacity > 0
            radius: Design.radiusControl
            color: "transparent"
            border.width: root.strokeWidth + 2
            border.color: Theme.alpha(Theme.shadow, Theme.shadow.a * root.outlineOpacity)
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            visible: root.kind !== "trace" && root.kind !== "sweep" && root.kind !== "sway" && root.outlineOpacity > 0
            radius: Math.max(0, Design.radiusControl - 2)
            color: "transparent"
            border.width: root.strokeWidth
            border.color: root.outlineTint
        }

        Rectangle {
            visible: root.kind === "trace"
            x: 0
            y: 0
            width: Math.min(1, root.traceProgress * 4) * parent.width
            height: root.strokeWidth
            color: root.outlineTint
        }

        Rectangle {
            visible: root.kind === "trace"
            x: parent.width - root.strokeWidth
            y: 0
            width: root.strokeWidth
            height: Math.min(1, Math.max(0, root.traceProgress * 4 - 1)) * parent.height
            color: root.outlineTint
        }

        Rectangle {
            visible: root.kind === "trace"
            y: parent.height - root.strokeWidth
            width: Math.min(1, Math.max(0, root.traceProgress * 4 - 2)) * parent.width
            x: parent.width - width
            height: root.strokeWidth
            color: root.outlineTint
        }

        Rectangle {
            visible: root.kind === "trace"
            x: 0
            width: root.strokeWidth
            height: Math.min(1, Math.max(0, root.traceProgress * 4 - 3)) * parent.height
            y: parent.height - height
            color: root.outlineTint
        }
    }

    NumberAnimation on traceProgress {
        running: root.active && root.kind === "trace" && !Design.reducedMotion
        from: 0
        to: 1
        duration: Math.round(root.duration * 0.73)
        easing.type: Easing.OutCubic
    }

    NumberAnimation on sweepProgress {
        running: root.active && root.kind === "sweep" && !Design.reducedMotion
        from: 0
        to: 1
        duration: Math.round(root.duration * 0.72)
        easing.type: Easing.OutCubic
    }

    SequentialAnimation on swayProgress {
        running: root.active && root.kind === "sway" && !Design.reducedMotion
        NumberAnimation {
            from: 0
            to: 1
            duration: Math.round(root.duration * 0.52)
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            to: 0.32
            duration: Math.round(root.duration * 0.28)
            easing.type: Easing.InOutCubic
        }
    }
}

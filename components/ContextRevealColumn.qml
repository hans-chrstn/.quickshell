import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    required property bool expanded

    opacity: expanded ? 1 : 0
    visible: opacity > 0
    enabled: expanded
    transform: Translate {
        y: root.expanded ? 0 : -Design.space8

        Behavior on y {
            enabled: !Design.reducedMotion
            NumberAnimation {
                duration: Design.motionTravelDuration
                easing.type: Easing.OutCubic
            }
        }
    }

    Behavior on opacity {
        enabled: !Design.reducedMotion
        NumberAnimation {
            duration: Design.motionStateDuration
            easing.type: Easing.OutCubic
        }
    }
}

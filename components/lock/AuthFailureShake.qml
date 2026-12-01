import QtQuick
import qs.core

SequentialAnimation {
    id: root

    required property var targetItem

    NumberAnimation {
        target: root.targetItem
        property: "x"
        to: -Design.errorShakeDistance
        duration: Design.errorShakeStepDuration
    }
    NumberAnimation {
        target: root.targetItem
        property: "x"
        to: Design.errorShakeDistance
        duration: Design.errorShakeStepDuration
    }
    NumberAnimation {
        target: root.targetItem
        property: "x"
        to: -Design.errorShakeDistance * 0.6
        duration: Design.errorShakeStepDuration
    }
    NumberAnimation {
        target: root.targetItem
        property: "x"
        to: Design.errorShakeDistance * 0.35
        duration: Design.errorShakeStepDuration
    }
    NumberAnimation {
        target: root.targetItem
        property: "x"
        to: 0
        duration: Design.errorShakeStepDuration
    }
}

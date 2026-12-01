import QtQuick
import qs.core

Rectangle {
    id: root

    required property string label
    property bool primary: false
    signal activated

    implicitWidth: Math.max(Design.minimumTouchTarget, labelText.implicitWidth + Design.space24)
    implicitHeight: Design.minimumTouchTarget
    activeFocusOnTab: enabled
    radius: Design.radiusControl
    color: primary ? Theme.accent : (hover.hovered ? Theme.fillElevated : "transparent")
    border.width: activeFocus ? 1 : 0
    border.color: Theme.focusRing
    scale: tap.pressed ? 0.97 : 1
    opacity: enabled ? 1 : 0.45

    Behavior on color {
        ColorAnimation {
            duration: Design.motionStateDuration
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: Design.motionPressDuration
            easing.type: Design.motionStandardEasing
        }
    }

    Text {
        id: labelText
        anchors.centerIn: parent
        text: root.label
        color: primary ? Theme.textPrimary : (hover.hovered ? Theme.textPrimary : Theme.textSecondary)
        font.family: Design.fontText
        font.pixelSize: Design.typeLabel
        font.weight: Font.Medium
    }

    HoverHandler {
        id: hover
    }
    TapHandler {
        id: tap
        enabled: root.enabled
        acceptedButtons: Qt.LeftButton
        onTapped: root.activated()
    }

    Keys.onPressed: event => {
        if (root.enabled && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)) {
            root.activated();
            event.accepted = true;
        }
    }

    Accessible.role: Accessible.Button
    Accessible.name: label
}

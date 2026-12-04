import QtQuick
import qs.core
import qs.components

InteractionFrame {
    id: root

    required property string glyph
    required property string accessibleName
    property bool active: false
    property bool attention: false
    signal activated

    implicitWidth: Design.controlRailButtonSize
    implicitHeight: Design.controlRailButtonSize
    cornerRadius: width / 2
    selected: false
    accentColor: Theme.accent
    selectionFillEnabled: false
    accentSelectedOutline: false
    baseColor: "transparent"
    hoverColor: Theme.interactionHover
    onTriggered: activated()

    Accessible.name: accessibleName
    Accessible.role: Accessible.Button

    IslandGlyph {
        anchors.centerIn: parent
        width: 19
        height: 19
        name: root.glyph
        glyphColor: root.active ? Theme.accent : root.hovered ? Theme.textPrimary : Theme.textSecondary
    }

    Rectangle {
        visible: root.attention
        anchors.right: parent.right
        anchors.rightMargin: Design.space6
        anchors.top: parent.top
        anchors.topMargin: Design.space6
        width: Design.space4
        height: Design.space4
        radius: width / 2
        color: Theme.accent
    }

    IslandToolTip {
        visible: root.hovered && root.enabled
        text: root.accessibleName
    }
}

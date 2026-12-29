import QtQuick
import qs.components
import qs.core

Item {
    id: root

    required property var action
    property bool highlighted: false
    signal hovered
    signal triggered

    readonly property bool actionEnabled: action?.enabled !== false
    readonly property bool destructive: action?.destructive === true
    readonly property bool hasAppIcon: Boolean(action?.icon)
    readonly property bool hasGlyph: Boolean(action?.glyph)
    readonly property bool selectedAction: action?.selected === true
    readonly property int rowHeight: action?.subtitle ? 56 : Design.minimumTouchTarget
    implicitHeight: rowHeight + (action?.separatorBefore === true ? Design.space8 : 0)
    opacity: actionEnabled ? 1 : 0.34

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        visible: root.action?.separatorBefore === true
        color: Theme.separator
    }

    Item {
        x: 0
        width: root.width
        anchors.bottom: parent.bottom
        height: root.rowHeight

        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: Design.space4
            anchors.rightMargin: Design.space4
            radius: Design.radiusControl
            color: root.highlighted && root.actionEnabled ? (root.destructive ? Theme.tintStrong(Theme.danger) : Theme.interactionSelected) : "transparent"

            Behavior on color {
                ColorAnimation {
                    duration: Design.motionStateDuration
                    easing.type: Design.motionStandardEasing
                }
            }
        }

        AppIdentity {
            visible: root.hasAppIcon
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Design.space12
            anchors.rightMargin: root.selectedAction ? Design.space32 : Design.space12
            anchors.verticalCenter: parent.verticalCenter
            title: String(root.action?.label || "")
            subtitle: String(root.action?.subtitle || "")
            icon: root.action?.icon || ""
            iconSize: 22
            titleColor: root.destructive ? Theme.danger : Theme.textPrimary
        }

        IslandGlyph {
            visible: root.hasGlyph && !root.hasAppIcon
            x: Design.space12
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            height: 18
            name: String(root.action?.glyph || "apps")
            glyphColor: root.destructive ? Theme.danger : Theme.textSecondary
        }

        Text {
            visible: !root.hasAppIcon
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: root.hasGlyph ? Design.space12 + 18 + Design.space8 : Design.space12
            width: parent.width - x - (root.selectedAction || shortcutText.visible ? Design.space32 : Design.space12)
            text: String(root.action?.label || "")
            color: root.destructive ? Theme.danger : Theme.textPrimary
            elide: Text.ElideRight
            font.family: Design.fontText
            font.pixelSize: Design.typeBody
            font.weight: Font.Medium
            textFormat: Text.PlainText
        }

        Text {
            id: shortcutText

            anchors.right: parent.right
            anchors.rightMargin: Design.space12
            anchors.verticalCenter: parent.verticalCenter
            visible: text.length > 0 && !root.selectedAction
            text: String(root.action?.shortcut || "")
            color: Theme.textTertiary
            font.family: Design.fontText
            font.pixelSize: Design.typeLabel
        }

        IslandGlyph {
            visible: root.selectedAction
            anchors.right: parent.right
            anchors.rightMargin: Design.space12
            anchors.verticalCenter: parent.verticalCenter
            width: 17
            height: 17
            name: "checkmark"
            glyphColor: Theme.accent
        }
    }

    HoverHandler {
        enabled: root.actionEnabled
        onHoveredChanged: if (hovered)
            root.hovered()
    }
    MouseArea {
        anchors.fill: parent
        enabled: root.actionEnabled
        acceptedButtons: Qt.LeftButton
        onClicked: root.triggered()
    }
}

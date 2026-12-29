import QtQuick
import qs.core

Item {
    id: root

    required property string title
    property string subtitle: ""
    property var icon: ""
    property int iconSize: 24
    property bool compact: false
    property color titleColor: Theme.textPrimary

    implicitHeight: compact ? iconSize : subtitle.length > 0 ? Math.max(iconSize, 42) : Math.max(iconSize, 28)
    height: implicitHeight

    AppIcon {
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        name: root.title
        icon: root.icon
        iconSize: root.iconSize
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: root.iconSize + Design.space12
        anchors.verticalCenter: parent.verticalCenter
        spacing: Design.space2
        visible: !root.compact

        Text {
            width: parent.width
            text: root.title
            color: root.titleColor
            font.family: Design.fontText
            font.pixelSize: Design.typeBody
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }

        Text {
            width: parent.width
            visible: text.length > 0
            text: root.subtitle
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeLabel
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }
    }
}

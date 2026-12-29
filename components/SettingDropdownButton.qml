import QtQuick
import QtQuick.Layouts
import qs.core

HighlightableSurface {
    id: root

    required property string label
    property var icon: ""
    signal clicked

    implicitWidth: Math.max(Design.minimumTouchTarget * 2, dropdownLabel.implicitWidth + Design.space16 * 2 + Design.space20 + (icon ? Design.space20 + Design.space8 : 0))
    implicitHeight: Design.minimumTouchTarget
    baseColor: Theme.fillElevated
    cornerRadius: Design.radiusControl
    accessibleName: "Choose " + label
    onSurfaceActivated: root.clicked()

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Design.space12
        anchors.rightMargin: Design.space12
        spacing: Design.space8

        AppIcon {
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            visible: Boolean(root.icon)
            name: root.label
            icon: root.icon
            iconSize: 20
        }

        Text {
            id: dropdownLabel
            Layout.fillWidth: true
            text: root.label
            color: Theme.textPrimary
            font.family: Design.fontText
            font.pixelSize: Design.typeLabel
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }

        IslandGlyph {
            Layout.preferredWidth: 14
            Layout.preferredHeight: 14
            name: "chevronRight"
            rotation: 90
            glyphColor: Theme.textSecondary
        }
    }
}

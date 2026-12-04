import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core

RowLayout {
    id: root

    required property string title
    required property string description
    required property bool checked
    property bool controlEnabled: true
    signal toggled(bool enabled)

    implicitHeight: 60
    spacing: Design.space12

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Design.space2
        Text {
            text: root.title
            color: Theme.textPrimary
            font.family: Design.fontText
            font.pixelSize: Design.typeBody
            font.weight: Font.Medium
        }
        Text {
            Layout.fillWidth: true
            text: root.description
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeCaption
            elide: Text.ElideRight
        }
    }
    ToggleSwitch {
        checked: root.checked
        enabled: root.controlEnabled
        accessibleName: root.title
        onToggled: enabled => root.toggled(enabled)
    }
}

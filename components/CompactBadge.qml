import QtQuick
import qs.core

Item {
    id: root

    required property string text
    implicitWidth: 28
    implicitHeight: 28

    Text {
        anchors.centerIn: parent
        text: root.text
        color: Theme.textSecondary
        font.family: Design.fontMono
        font.pixelSize: Design.typeLabel
        font.weight: Font.Medium
    }
}

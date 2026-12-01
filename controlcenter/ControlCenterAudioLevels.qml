import QtQuick
import qs.core
import qs.controlcenter

Item {
    id: root

    Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        spacing: Design.space12

        AudioLevelCard {
            role: "output"
            width: parent.width
            height: 150
        }

        AudioLevelCard {
            role: "input"
            width: parent.width
            height: 150
        }
    }
}

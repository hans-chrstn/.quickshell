import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.core

Control {
    id: root

    property string heading: ""
    property Component sectionContent: null

    padding: Design.space16

    background: Rectangle {
        radius: Design.radiusControl
        color: Theme.fillSubtle
        border.color: Theme.separatorQuiet
    }

    contentItem: ColumnLayout {
        spacing: Design.space12

        Text {
            Layout.fillWidth: true
            visible: root.heading.length > 0
            text: root.heading
            color: Theme.textPrimary
            font.family: Design.fontText
            font.pixelSize: Design.typeBody
            font.weight: Font.DemiBold
        }

        Loader {
            Layout.fillWidth: true
            sourceComponent: root.sectionContent
        }
    }
}

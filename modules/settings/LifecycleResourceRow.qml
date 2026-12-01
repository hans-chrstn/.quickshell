import QtQuick
import QtQuick.Layouts
import qs.core

Item {
    id: root

    required property var record
    required property string stateLabel

    implicitHeight: 96

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Design.space4
        anchors.rightMargin: Design.space4
        anchors.topMargin: Design.space8
        anchors.bottomMargin: Design.space8
        spacing: Design.space8

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space12

            Text {
                Layout.fillWidth: true
                text: root.record.resourceId ?? "Unknown resource"
                color: Theme.textPrimary
                font.family: Design.fontMono
                font.pixelSize: Design.typeBody
                font.weight: Font.Medium
                elide: Text.ElideMiddle
            }

            Text {
                text: root.stateLabel
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeData
            }
        }

        Text {
            Layout.fillWidth: true
            text: (root.record.owner || "No owner") + "    " + (root.record.classification || "Unknown type")
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeData
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            text: (root.record.loadCount ?? 0) + " loads     Active " + root.formatDuration(root.record.activeDurationMs) + "     Average " + Math.round(Number(root.record.averageLoadDurationMs) || 0) + " ms     Peak " + Math.round(Number(root.record.maximumLoadDurationMs) || 0) + " ms"
            color: Theme.textSecondary
            font.family: Design.fontMono
            font.pixelSize: Design.typeData
            elide: Text.ElideRight
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Theme.separatorQuiet
    }

    function formatDuration(milliseconds) {
        const seconds = Math.max(0, Number(milliseconds) || 0) / 1000;
        if (seconds < 60)
            return seconds.toFixed(seconds < 10 ? 1 : 0) + "s";
        return Math.floor(seconds / 60) + "m " + Math.floor(seconds % 60) + "s";
    }
}

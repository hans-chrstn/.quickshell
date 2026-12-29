import QtQuick
import qs.components
import qs.core

ListView {
    id: root

    property int bandCount: 0
    property int selectedBand: 0
    property string channel: "left"
    property var values: ({})
    property bool editingEnabled: false
    signal bandSelected(int index)
    signal frequencyEdited(string propertyName, string value)

    function labelForFrequency(value) {
        const frequency = Number(value);
        if (!Number.isFinite(frequency))
            return "—";
        return frequency >= 1000 ? Number((frequency / 1000).toFixed(1)) + "k" : String(Math.round(frequency));
    }

    orientation: ListView.Horizontal
    model: Math.max(0, bandCount)
    currentIndex: selectedBand
    spacing: Design.space4
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    onCurrentIndexChanged: {
        if (currentIndex >= 0)
            positionViewAtIndex(currentIndex, ListView.Contain);
    }

    delegate: Item {
        required property int index
        readonly property bool selected: index === root.selectedBand

        readonly property string frequencyName: root.channel + ":band" + index + "Frequency"
        readonly property real frequency: Number(root.values[frequencyName])
        readonly property bool frequencyKnown: root.values[frequencyName] !== undefined && Number.isFinite(frequency)

        width: 56
        height: root.height
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: "Select equalizer band " + (index + 1)
        Accessible.selected: selected
        Keys.onReturnPressed: root.bandSelected(index)
        Keys.onSpacePressed: root.bandSelected(index)
        Keys.onLeftPressed: root.bandSelected(Math.max(0, index - 1))
        Keys.onRightPressed: root.bandSelected(Math.min(root.bandCount - 1, index + 1))

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            text: String(index + 1).padStart(2, "0")
            color: parent.selected ? Theme.textPrimary : Theme.textSecondary
            font.family: Design.fontMono
            font.pixelSize: Design.typeCaption
            font.weight: parent.selected ? Font.DemiBold : Font.Normal
        }

        ValueSlider {
            id: frequencySlider
            objectName: "bandFrequencySlider"
            anchors.horizontalCenter: parent.horizontalCenter
            y: 22
            width: 38
            height: root.height - 52
            orientation: Qt.Vertical
            from: 0
            to: 1
            stepSize: 0.001
            value: parent.frequencyKnown ? Math.log(Math.max(10, Math.min(24000, parent.frequency)) / 10) / Math.log(2400) : 0
            enabled: root.editingEnabled && parent.frequencyKnown
            commitOnRelease: true
            Accessible.name: "Band " + (parent.index + 1) + " frequency in hertz"
            onEditRequested: position => root.frequencyEdited(parent.frequencyName, String(Number((10 * Math.pow(2400, position)).toFixed(2))))
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.height - height - 8
            text: root.labelForFrequency(parent.frequency)
            color: parent.selected ? Theme.textPrimary : Theme.textSecondary
            font.family: Design.fontMono
            font.pixelSize: Design.typeCaption
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: Design.space8
            anchors.rightMargin: Design.space8
            height: 2
            radius: 1
            color: Theme.textPrimary
            opacity: parent.selected ? 1 : 0
        }

        MouseArea {
            anchors.left: parent.left
            anchors.right: parent.right
            height: 20
            onClicked: root.bandSelected(index)
        }
    }
}

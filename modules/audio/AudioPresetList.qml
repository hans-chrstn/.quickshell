import QtQuick
import QtQuick.Controls
import qs.components
import qs.components.input
import qs.components.scrolling
import qs.core
import "../../services/audio/AudioEffectsPresentationModel.js" as AudioEffectsPresentationModel

Item {
    id: root

    required property var effects
    required property string pipeline
    property string selectedPreset: ""
    property bool assignmentMode: false
    property string markedPreset: ""
    signal selectionRequested(string preset)
    signal presetRequested(string pipeline, string preset)

    readonly property var allRows: AudioEffectsPresentationModel.rows(effects, pipeline)
    readonly property var rows: AudioEffectsPresentationModel.matchingRows(allRows, searchField.text)
    readonly property real rowHeight: 44
    readonly property bool controlsReady: AudioEffectsPresentationModel.controlsReady(effects)

    onRowsChanged: {
        if (rows.length > 0 && AudioEffectsPresentationModel.indexForName(rows, selectedPreset) < 0)
            selectionRequested(rows[0].name);
    }

    function moveSelection(step) {
        const preset = AudioEffectsPresentationModel.movedSelection(rows, selectedPreset, step);
        if (preset.length === 0)
            return false;
        selectionRequested(preset);
        const index = AudioEffectsPresentationModel.indexForName(rows, preset);
        if (index >= 0)
            presetList.positionViewAtIndex(index, ListView.Contain);
        return true;
    }

    function selectBoundary(last) {
        if (rows.length === 0)
            return false;
        const index = last ? rows.length - 1 : 0;
        selectionRequested(rows[index].name);
        presetList.positionViewAtIndex(index, ListView.Contain);
        return true;
    }

    function activateSelected() {
        const index = AudioEffectsPresentationModel.indexForName(rows, selectedPreset);
        if (index < 0 || !controlsReady)
            return false;
        presetRequested(pipeline, rows[index].name);
        return true;
    }

    DecoratedTextField {
        id: searchField
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 42
        leadingGlyph: "search"
        placeholderText: "Find a preset"
        maximumLength: 96
        Accessible.name: "Search presets"
        onAccepted: root.activateSelected()
    }

    Text {
        anchors.centerIn: parent
        visible: root.rows.length === 0
        text: root.allRows.length > 0 && searchField.text.trim().length > 0 ? "No matching presets" : AudioEffectsPresentationModel.emptyMessage(root.effects, root.pipeline)
        color: Theme.textSecondary
        font.family: Design.fontText
        font.pixelSize: Design.typeBody
    }

    ListView {
        id: presetList

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: searchField.bottom
        anchors.topMargin: Design.space8
        anchors.bottom: parent.bottom
        anchors.rightMargin: 9
        visible: root.rows.length > 0
        clip: true
        model: root.rows
        spacing: 2
        boundsBehavior: Flickable.StopAtBounds
        reuseItems: true
        ScrollBar.vertical: MinimalScrollBar {}

        SmoothScrollBehavior {
            target: presetList
            wheelStep: root.rowHeight
        }

        delegate: Item {
            id: row

            required property int index
            required property var modelData
            readonly property bool selected: root.selectedPreset === modelData.name
            readonly property bool applying: root.effects.busy === true && root.effects.operation?.kind === "preset" && root.effects.operation?.pipeline === root.pipeline && root.effects.operation?.preset === modelData.name

            width: presetList.width
            height: root.rowHeight

            HighlightableSurface {
                anchors.fill: parent
                selected: row.selected
                focused: row.applying
                interactive: root.controlsReady
                hoverEnabled: root.controlsReady
                accentColor: Theme.textSecondary
                baseColor: "transparent"
                cornerRadius: Design.radiusControl
                accessibleName: row.modelData.name + (row.modelData.active ? ", active" : "")
                onSurfaceActivated: {
                    root.selectionRequested(row.modelData.name);
                    if (root.assignmentMode || !row.modelData.active)
                        root.presetRequested(root.pipeline, row.modelData.name);
                }
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Design.space12
                anchors.verticalCenter: parent.verticalCenter
                width: 22
                text: String(row.index + 1).padStart(2, "0")
                color: Theme.textTertiary
                font.family: Design.fontMono
                font.pixelSize: Design.typeCaption
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 42
                anchors.right: status.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.name
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: 13
                font.weight: row.modelData.active ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
            }

            Text {
                id: status

                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: row.applying ? "" : root.assignmentMode ? root.markedPreset === row.modelData.name ? "Assigned" : "" : row.modelData.active ? "Active" : ""
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: 10
            }

            IslandGlyph {
                anchors.right: parent.right
                anchors.rightMargin: Design.space12
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 16
                visible: row.applying
                name: "repeat"
                glyphColor: Theme.textSecondary

                NumberAnimation on rotation {
                    from: 0
                    to: 360
                    duration: Design.motionTravelDuration * 5
                    loops: Animation.Infinite
                    running: row.applying && !Design.reducedMotion
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.leftMargin: 42
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                visible: row.index < root.rows.length - 1
                color: Theme.separator
                opacity: 0.56
            }
        }
    }
}

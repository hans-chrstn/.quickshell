import QtQuick
import Quickshell
import qs.components
import qs.components.filepicker
import qs.core
import qs.services.capture

PanelWindow {
    id: root

    readonly property string screenName: screen?.name || ""
    property bool dragging: false
    property real startX: 0
    property real startY: 0
    property real currentX: 0
    property real currentY: 0
    property bool directoryPickerOpen: false
    property bool actionRevealSeen: false
    readonly property real selectionX: dragging ? Math.min(startX, currentX) : CaptureService.regionEnabled ? CaptureService.regionX / Math.max(1, screen?.devicePixelRatio || 1) : 0
    readonly property real selectionY: dragging ? Math.min(startY, currentY) : CaptureService.regionEnabled ? CaptureService.regionY / Math.max(1, screen?.devicePixelRatio || 1) : 0
    readonly property real selectionWidth: dragging ? Math.abs(currentX - startX) : CaptureService.regionEnabled ? CaptureService.regionWidth / Math.max(1, screen?.devicePixelRatio || 1) : 0
    readonly property real selectionHeight: dragging ? Math.abs(currentY - startY) : CaptureService.regionEnabled ? CaptureService.regionHeight / Math.max(1, screen?.devicePixelRatio || 1) : 0

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"
    exclusiveZone: 0
    aboveWindows: true
    focusable: true
    visible: CaptureService.pickingRegion && CaptureService.targetScreenName === screenName

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                if (root.directoryPickerOpen)
                    root.directoryPickerOpen = false;
                else
                    CaptureService.cancelPick();
                event.accepted = true;
            }
        }
    }

    Connections {
        target: CaptureService
        function onPickingRegionChanged() {
            if (!CaptureService.pickingRegion)
                root.directoryPickerOpen = false;
        }
        function onDestinationRequested() {
            if (root.visible)
                root.directoryPickerOpen = true;
        }
        function onSelectionReadyChanged() {
            if (!CaptureService.selectionReady || !root.visible)
                return;
            if (!root.actionRevealSeen) {
                actionBar.opacity = 0;
                actionOffset.y = Design.space12;
                actionEntrance.start();
                root.actionRevealSeen = true;
            } else {
                actionBar.opacity = 1;
                actionOffset.y = 0;
            }
        }
    }

    Rectangle {
        visible: root.directoryPickerOpen
        anchors.fill: parent
        color: Theme.alpha(Theme.envelopeOpaque, 0.48)
    }

    Rectangle {
        visible: !root.directoryPickerOpen
        x: 0
        y: 0
        width: root.width
        height: root.selectionY
        color: Theme.alpha(Theme.envelopeOpaque, 0.48)
    }

    Rectangle {
        visible: !root.directoryPickerOpen
        x: 0
        y: root.selectionY
        width: root.selectionX
        height: root.selectionHeight
        color: Theme.alpha(Theme.envelopeOpaque, 0.48)
    }

    Rectangle {
        visible: !root.directoryPickerOpen
        x: root.selectionX + root.selectionWidth
        y: root.selectionY
        width: Math.max(0, root.width - x)
        height: root.selectionHeight
        color: Theme.alpha(Theme.envelopeOpaque, 0.48)
    }

    Rectangle {
        visible: !root.directoryPickerOpen
        x: 0
        y: root.selectionY + root.selectionHeight
        width: root.width
        height: Math.max(0, root.height - y)
        color: Theme.alpha(Theme.envelopeOpaque, 0.48)
    }

    Rectangle {
        x: root.selectionX
        y: root.selectionY
        width: root.selectionWidth
        height: root.selectionHeight
        visible: !root.directoryPickerOpen && width > 0 && height > 0
        color: "transparent"
        border.color: Theme.accent
        border.width: 2
    }

    Text {
        x: root.selectionX
        y: root.selectionY >= 32 ? root.selectionY - 26 : root.selectionY + root.selectionHeight + Design.space8
        visible: !root.directoryPickerOpen && root.selectionWidth > 0 && root.selectionHeight > 0
        text: Math.round(root.selectionWidth * (root.screen?.devicePixelRatio || 1)) + " × " + Math.round(root.selectionHeight * (root.screen?.devicePixelRatio || 1)) + " px"
        color: Theme.textPrimary
        font.family: Design.fontMono
        font.pixelSize: Design.typeBody
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Design.space24
        visible: !root.directoryPickerOpen
        text: "Drag to select an exact region"
        color: Theme.textPrimary
        font.family: Design.fontText
        font.pixelSize: Design.typeBody
        font.weight: Font.DemiBold
    }

    GlyphButton {
        anchors.right: parent.right
        anchors.rightMargin: Design.space24
        y: Design.space16
        glyph: "close"
        accessibleName: "Cancel region selection"
        onActivated: CaptureService.cancelPick()
    }

    GlassCard {
        id: actionBar
        z: 10
        visible: CaptureService.selectionReady && root.visible && !root.directoryPickerOpen
        x: Math.max(Design.space16, Math.min(root.width - width - Design.space16, root.selectionX + root.selectionWidth - width))
        y: root.selectionY + root.selectionHeight + height + Design.space12 < root.height ? root.selectionY + root.selectionHeight + Design.space12 : Math.max(Design.space16, root.selectionY - height - Design.space12)
        width: CaptureService.mode === "record" ? 350 : 464
        height: 56
        cornerRadius: Design.radiusGrouped
        emphasis: 1
        transform: Translate {
            id: actionOffset
        }

        Row {
            anchors.fill: parent
            anchors.margins: Design.space8
            spacing: Design.space4

            Repeater {
                model: CaptureService.mode === "record" ? [
                    {
                        id: "save",
                        label: "Record"
                    },
                    {
                        id: "saveTo",
                        label: "Save to"
                    },
                    {
                        id: "adjust",
                        label: "Adjust"
                    }
                ] : [
                    {
                        id: "save",
                        label: "Save"
                    },
                    {
                        id: "saveTo",
                        label: "Save to"
                    },
                    {
                        id: "adjust",
                        label: "Adjust"
                    },
                    {
                        id: "draw",
                        label: "Draw"
                    }
                ]

                HighlightableSurface {
                    required property var modelData
                    width: (actionBar.width - Design.space16 - (CaptureService.mode === "record" ? 2 : 3) * Design.space4) / (CaptureService.mode === "record" ? 3 : 4)
                    height: parent.height
                    baseColor: modelData.id === "save" ? Theme.interactionSelected : "transparent"
                    outlineColor: modelData.id === "save" ? Theme.separatorStrong : "transparent"
                    cornerRadius: Design.radiusControl
                    accessibleName: modelData.label + (modelData.id === "saveTo" ? " selected region to another folder" : " selected region")
                    onSurfaceActivated: {
                        if (modelData.id === "save")
                            CaptureService.commitPick("save");
                        else if (modelData.id === "saveTo")
                            CaptureService.commitPick("saveTo");
                        else if (modelData.id === "adjust")
                            CaptureService.adjustPick();
                        else
                            CaptureService.commitPick("draw");
                    }

                    Text {
                        anchors.centerIn: parent
                        text: parent.modelData.label
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        font.weight: parent.modelData.id === "save" ? Font.DemiBold : Font.Medium
                    }
                }
            }
        }
    }

    SequentialAnimation {
        id: actionEntrance
        ParallelAnimation {
            NumberAnimation {
                target: actionBar
                property: "opacity"
                from: 0
                to: 1
                duration: Design.reducedMotion ? 0 : Design.motionTravelDuration
                easing.type: Design.motionStandardEasing
            }
            NumberAnimation {
                target: actionOffset
                property: "y"
                from: Design.space12
                to: 0
                duration: Design.reducedMotion ? 0 : Design.motionTravelDuration
                easing.type: Design.motionStandardEasing
            }
        }
    }

    GlassCard {
        z: 20
        anchors.centerIn: parent
        width: Math.min(root.width - Design.space24 * 2, 680)
        height: Math.min(root.height - Design.space24 * 2, 580)
        visible: root.directoryPickerOpen && root.visible
        cornerRadius: Design.radiusWorkspace
        emphasis: 1

        FilePicker {
            anchors.fill: parent
            anchors.margins: Design.space16
            mode: "directory"
            initialPath: Quickshell.env("HOME") || "/"
            onAccepted: paths => {
                if (CaptureService.commitPickTo(paths[0] || ""))
                    root.directoryPickerOpen = false;
            }
            onCanceled: root.directoryPickerOpen = false
        }
    }

    MouseArea {
        anchors.fill: parent
        z: -1
        cursorShape: Qt.CrossCursor
        onPressed: mouse => {
            root.startX = mouse.x;
            root.startY = mouse.y;
            root.currentX = mouse.x;
            root.currentY = mouse.y;
            root.dragging = true;
        }
        onPositionChanged: mouse => {
            if (pressed) {
                root.currentX = mouse.x;
                root.currentY = mouse.y;
            }
        }
        onReleased: mouse => {
            root.currentX = mouse.x;
            root.currentY = mouse.y;
            const scale = root.screen?.devicePixelRatio || 1;
            const x = Math.round(Math.min(root.startX, mouse.x) * scale);
            const y = Math.round(Math.min(root.startY, mouse.y) * scale);
            const width = Math.round(Math.abs(root.startX - mouse.x) * scale);
            const height = Math.round(Math.abs(root.startY - mouse.y) * scale);
            root.dragging = false;
            if (width > 3 && height > 3)
                CaptureService.finishPick(x, y, width, height);
            else
                CaptureService.cancelPick();
        }
    }
}

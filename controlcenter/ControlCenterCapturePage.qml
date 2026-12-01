import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.components.input
import qs.core
import qs.modules.settings
import qs.services.capture
import qs.services.controlcenter

FocusScope {
    id: root

    readonly property bool busy: ["countdown", "working", "recording", "stopping"].includes(CaptureService.phase)

    focus: true
    Component.onCompleted: {
        if (!CaptureService.selectedScreen)
            CaptureService.selectScreen(ControlCenterService.targetScreenName);
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            ControlCenterService.close();
            event.accepted = true;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Design.space20
        spacing: Design.space12

        RowLayout {
            Layout.fillWidth: true

            Text {
                Layout.fillWidth: true
                text: "Capture"
                color: Theme.textPrimary
                font.family: Design.fontDisplay
                font.pixelSize: Design.typeDisplay
                font.weight: Font.DemiBold
            }

            GlyphButton {
                glyph: "close"
                accessibleName: "Close Capture"
                onActivated: ControlCenterService.close()
            }
        }

        SegmentedPageBar {
            Layout.fillWidth: true
            enabled: !root.busy
            pages: [
                {
                    id: "screenshot",
                    label: "Screenshot"
                },
                {
                    id: "record",
                    label: "Record"
                }
            ]
            currentPage: CaptureService.mode
            onPageSelected: pageId => CaptureService.mode = pageId
        }

        Text {
            text: "Display"
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeLabel
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space8

            Repeater {
                model: Quickshell.screens

                HighlightableSurface {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    selected: CaptureService.targetScreenName === modelData.name
                    selectionFillEnabled: false
                    accentSelectedOutline: selected
                    baseColor: "transparent"
                    cornerRadius: Design.radiusControl
                    accessibleName: "Capture display " + modelData.name
                    enabled: !root.busy
                    onSurfaceActivated: ControlCenterService.openItem("capture", modelData.name)

                    Text {
                        anchors.centerIn: parent
                        text: modelData.name
                        color: parent.selected ? Theme.textPrimary : Theme.textSecondary
                        font.family: Design.fontMono
                        font.pixelSize: Design.typeLabel
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            SettingToggle {
                Layout.fillWidth: true
                title: "Region"
                description: CaptureService.regionEnabled ? CaptureService.regionWidth + " × " + CaptureService.regionHeight + " px" : "Full display"
                checked: CaptureService.regionEnabled
                enabled: !root.busy && CaptureService.regionSupported
                onToggled: checked => CaptureService.regionEnabled = checked
            }
            HighlightableSurface {
                Layout.preferredWidth: 132
                Layout.preferredHeight: 40
                enabled: !root.busy && CaptureService.regionSupported
                baseColor: Theme.surfaceGrouped
                outlineColor: Theme.separatorStrong
                cornerRadius: Design.radiusControl
                accessibleName: "Select capture area on screen"
                onSurfaceActivated: CaptureService.beginPick()

                Row {
                    anchors.centerIn: parent
                    spacing: Design.space8

                    IslandGlyph {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        height: 16
                        name: "crop"
                        glyphColor: Theme.textSecondary
                    }

                    Text {
                        text: "Select area"
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        font.weight: Font.Medium
                    }
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            visible: CaptureService.regionEnabled
            enabled: !root.busy
            columns: 4
            columnSpacing: Design.space8
            rowSpacing: Design.space4

            Repeater {
                model: [
                    {
                        label: "X",
                        value: CaptureService.regionX
                    },
                    {
                        label: "Y",
                        value: CaptureService.regionY
                    },
                    {
                        label: "Width",
                        value: CaptureService.regionWidth
                    },
                    {
                        label: "Height",
                        value: CaptureService.regionHeight
                    }
                ]

                DecoratedTextField {
                    required property int index
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 62
                    label: modelData.label + " px"
                    text: String(modelData.value)
                    maximumLength: 5
                    clearable: false
                    invalid: !CaptureService.regionValid
                    onAccepted: {
                        const values = [CaptureService.regionX, CaptureService.regionY, CaptureService.regionWidth, CaptureService.regionHeight];
                        values[index] = Number(text);
                        CaptureService.setRegion(values[0], values[1], values[2], values[3]);
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: CaptureService.regionEnabled && !CaptureService.regionValid
            text: "Region must fit within " + CaptureService.physicalWidth + " × " + CaptureService.physicalHeight + " px"
            color: Theme.danger
            font.family: Design.fontText
            font.pixelSize: Design.typeLabel
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space8

            SegmentedPageBar {
                Layout.fillWidth: true
                visible: CaptureService.mode === "screenshot"
                enabled: !root.busy
                pages: [
                    {
                        id: "png",
                        label: "PNG"
                    },
                    {
                        id: "jpeg",
                        label: "JPEG"
                    }
                ]
                currentPage: CaptureService.imageFormat
                onPageSelected: pageId => CaptureService.imageFormat = pageId
            }

            SegmentedPageBar {
                Layout.fillWidth: true
                visible: CaptureService.mode === "record"
                enabled: !root.busy
                pages: [
                    {
                        id: "30",
                        label: "30 fps"
                    },
                    {
                        id: "60",
                        label: "60 fps"
                    }
                ]
                currentPage: String(CaptureService.frameRate)
                onPageSelected: pageId => CaptureService.frameRate = Number(pageId)
            }

            SegmentedPageBar {
                Layout.fillWidth: true
                enabled: !root.busy
                pages: [
                    {
                        id: "0",
                        label: "Now"
                    },
                    {
                        id: "3",
                        label: "3 s"
                    },
                    {
                        id: "5",
                        label: "5 s"
                    }
                ]
                currentPage: String(CaptureService.delaySeconds)
                onPageSelected: pageId => CaptureService.delaySeconds = Number(pageId)
            }
        }

        SettingToggle {
            Layout.fillWidth: true
            visible: CaptureService.mode === "screenshot"
            title: "Pointer"
            description: "Include cursor in image"
            checked: CaptureService.includePointer
            onToggled: checked => CaptureService.includePointer = checked
        }

        SettingToggle {
            Layout.fillWidth: true
            visible: CaptureService.mode === "record"
            title: "Desktop audio"
            description: "Include system sound"
            checked: CaptureService.includeAudio
            onToggled: checked => CaptureService.includeAudio = checked
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: CaptureService.regionEnabled ? 120 : 150

            Rectangle {
                id: frame
                anchors.centerIn: parent
                width: Math.min(parent.width - Design.space24 * 2, 260)
                height: width * Math.max(1, CaptureService.physicalHeight) / Math.max(1, CaptureService.physicalWidth)
                radius: Design.radiusControl
                color: Theme.fillSubtle
                border.color: Theme.separatorStrong
                clip: true

                Rectangle {
                    x: CaptureService.regionEnabled ? CaptureService.regionX / Math.max(1, CaptureService.physicalWidth) * parent.width : 0
                    y: CaptureService.regionEnabled ? CaptureService.regionY / Math.max(1, CaptureService.physicalHeight) * parent.height : 0
                    width: CaptureService.regionEnabled ? CaptureService.regionWidth / Math.max(1, CaptureService.physicalWidth) * parent.width : parent.width
                    height: CaptureService.regionEnabled ? CaptureService.regionHeight / Math.max(1, CaptureService.physicalHeight) * parent.height : parent.height
                    radius: CaptureService.regionEnabled ? Design.space4 : Design.radiusControl
                    color: CaptureService.regionEnabled ? Theme.alpha(Theme.accent, 0.12) : "transparent"
                    border.color: CaptureService.regionEnabled ? Theme.accent : "transparent"
                    border.width: CaptureService.regionEnabled ? 2 : 0
                }

                Text {
                    anchors.centerIn: parent
                    text: CaptureService.targetScreenName + "   " + CaptureService.physicalWidth + " × " + CaptureService.physicalHeight
                    color: Theme.textSecondary
                    font.family: Design.fontMono
                    font.pixelSize: Design.typeLabel
                }

                MouseArea {
                    property real startX: 0
                    property real startY: 0
                    anchors.fill: parent
                    enabled: !root.busy && CaptureService.regionSupported
                    cursorShape: Qt.CrossCursor
                    onPressed: mouse => {
                        startX = mouse.x;
                        startY = mouse.y;
                    }
                    onReleased: mouse => {
                        const left = Math.min(startX, mouse.x);
                        const top = Math.min(startY, mouse.y);
                        const right = Math.max(startX, mouse.x);
                        const bottom = Math.max(startY, mouse.y);
                        const scaleX = CaptureService.physicalWidth / Math.max(1, width);
                        const scaleY = CaptureService.physicalHeight / Math.max(1, height);
                        const x = Math.max(0, Math.floor(left * scaleX));
                        const y = Math.max(0, Math.floor(top * scaleY));
                        const w = Math.min(CaptureService.physicalWidth - x, Math.max(1, Math.ceil((right - left) * scaleX)));
                        const h = Math.min(CaptureService.physicalHeight - y, Math.max(1, Math.ceil((bottom - top) * scaleY)));
                        if (right - left >= 3 && bottom - top >= 3)
                            CaptureService.setRegion(x, y, w, h);
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: CaptureService.phase === "error" || CaptureService.phase === "done" || CaptureService.phase === "recording" || CaptureService.phase === "stopping"
            text: CaptureService.phase === "error" ? CaptureService.error : CaptureService.phase === "done" ? CaptureService.resultPath.split("/").pop() : CaptureService.phase === "stopping" ? "Finishing recording…" : "Recording " + CaptureService.targetScreenName
            color: CaptureService.phase === "error" ? Theme.danger : Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeLabel
            elide: Text.ElideMiddle
        }

        RowLayout {
            Layout.fillWidth: true

            HighlightableSurface {
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                baseColor: Theme.interactionSelected
                outlineColor: Theme.tintBorder(Theme.accent)
                cornerRadius: Design.radiusControl
                accessibleName: CaptureService.phase === "recording" ? "Stop recording" : CaptureService.phase === "countdown" ? "Cancel countdown" : CaptureService.mode === "record" ? "Start recording" : "Take screenshot"
                enabled: CaptureService.phase === "recording" || CaptureService.phase === "countdown" || !root.busy && CaptureService.regionValid
                onSurfaceActivated: {
                    if (CaptureService.phase === "recording" || CaptureService.phase === "countdown")
                        CaptureService.stop();
                    else
                        CaptureService.capture();
                }

                Text {
                    anchors.centerIn: parent
                    text: parent.accessibleName
                    color: Theme.textPrimary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    font.weight: Font.DemiBold
                }
            }

            SettingButton {
                visible: CaptureService.phase === "done"
                label: "Open"
                onClicked: CaptureService.openResult()
            }
        }
    }
}

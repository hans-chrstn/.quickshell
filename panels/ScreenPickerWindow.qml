import QtQuick
import Quickshell
import qs.components
import qs.core
import qs.services.screenpicker

PanelWindow {
    id: root

    required property var variantScreen
    readonly property string screenName: variantScreen?.name || ""
    property real startX: 0
    property real startY: 0
    property real cursorX: 0
    property real cursorY: 0
    property bool dragging: false
    readonly property bool regionHere: ScreenPickerService.regionMode && ScreenPickerService.regionScreenName === screenName
    readonly property bool chooserHere: ScreenPickerService.active && !ScreenPickerService.regionMode && ScreenPickerService.targetScreenName === screenName
    readonly property var candidate: ScreenPickerService.candidate
    readonly property var candidateOutput: (ScreenPickerService.request?.outputs || []).find(output => output.name === candidate?.id) || null
    readonly property var candidateWindow: (ScreenPickerService.request?.windows || []).find(window => window.id === candidate?.id) || null

    screen: variantScreen
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"
    exclusiveZone: 0
    aboveWindows: true
    focusable: visible
    visible: regionHere || chooserHere

    Rectangle {
        visible: root.chooserHere
        anchors.fill: parent
        color: Theme.scrim
        opacity: ScreenPickerService.closing ? 0 : 1
        Behavior on opacity {
            NumberAnimation {
                duration: Design.motionTravelDuration
                easing.type: Design.motionStandardEasing
            }
        }
    }

    RegionShade {
        visible: root.regionHere
        anchors.fill: parent
        selectionX: root.dragging ? Math.min(root.startX, root.cursorX) : 0
        selectionY: root.dragging ? Math.min(root.startY, root.cursorY) : 0
        selectionWidth: root.dragging ? Math.abs(root.startX - root.cursorX) : 0
        selectionHeight: root.dragging ? Math.abs(root.startY - root.cursorY) : 0
        opacity: ScreenPickerService.closing ? 0 : 1
        Behavior on opacity {
            NumberAnimation {
                duration: Design.motionTravelDuration
                easing.type: Design.motionStandardEasing
            }
        }
    }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ScreenPickerService.regionMode ? ScreenPickerService.cancelRegion() : ScreenPickerService.cancel()
    }

    GlassCard {
        id: chooser
        visible: opacity > 0
        enabled: root.chooserHere && root.candidate === null
        anchors.centerIn: parent
        width: Math.min(700, root.width - Design.space24 * 2)
        height: Math.min(650, root.height - Design.space24 * 2, Math.max(380, 128 + Math.ceil((ScreenPickerService.request?.outputs?.length || 0) / 2) * ((ScreenPickerService.request?.outputs?.length || 0) === 1 ? 390 : 230) + Math.min(ScreenPickerService.request?.windows?.length || 0, 3) * 54 + (ScreenPickerService.request?.allowToken ? 48 : 0)))
        cornerRadius: Design.radiusPanel
        scale: ScreenPickerService.closing || !root.chooserHere || root.candidate !== null ? 0.96 : 1
        opacity: ScreenPickerService.closing || !root.chooserHere || root.candidate !== null ? 0 : 1

        Behavior on scale {
            enabled: !Design.reducedMotion
            SpatialSpring {
                phase: ScreenPickerService.closing ? "exit" : "enter"
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Design.motionTravelDuration
                easing.type: Design.motionStandardEasing
            }
        }

        Column {
            anchors.fill: parent
            anchors.margins: Design.space24
            spacing: Design.space12

            Row {
                width: parent.width
                spacing: Design.space8

                Text {
                    width: parent.width - closeButton.width - Design.space8
                    text: "Choose what to share"
                    color: Theme.textPrimary
                    font.family: Design.fontDisplay
                    font.pixelSize: Design.typeTitle
                    font.weight: Font.DemiBold
                }

                GlyphButton {
                    id: closeButton
                    glyph: "close"
                    accessibleName: "Cancel screen sharing"
                    onActivated: ScreenPickerService.cancel()
                }
            }

            Flickable {
                width: parent.width
                height: Math.max(0, parent.height - (ScreenPickerService.request?.allowToken ? 102 : 54))
                contentWidth: width
                contentHeight: itemColumn.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: itemColumn
                    width: parent.width
                    spacing: Design.space12

                    Text {
                        width: parent.width
                        text: "Displays"
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                    }

                    Flow {
                        width: itemColumn.width
                        spacing: Design.space8

                        Repeater {
                            model: ScreenPickerService.request?.outputs || []
                            delegate: ScreenPickerDisplayCard {
                                required property var modelData
                                required property int index
                                output: modelData
                                order: index + 1
                                preferred: ScreenPickerService.targetScreenName === modelData.name
                                width: (ScreenPickerService.request?.outputs?.length || 0) === 1 ? itemColumn.width : (itemColumn.width - Design.space8) / 2
                                onScreenRequested: name => ScreenPickerService.prepare("screen", name)
                                onRegionRequested: name => ScreenPickerService.startRegion(name)
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        visible: (ScreenPickerService.request?.windows?.length || 0) > 0
                        text: "Windows"
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                    }

                    Repeater {
                        model: ScreenPickerService.request?.windows || []
                        delegate: HighlightableSurface {
                            required property var modelData
                            width: itemColumn.width
                            height: Design.minimumTouchTarget + Design.space8
                            cornerRadius: Design.radiusControl
                            accessibleName: "Share " + (modelData.title || modelData.app)
                            onSurfaceActivated: ScreenPickerService.prepare("window", modelData.id)

                            Row {
                                anchors.fill: parent
                                anchors.margins: Design.space12
                                spacing: Design.space12
                                IslandGlyph {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: "window"
                                    width: 20
                                    height: 20
                                    glyphColor: Theme.textSecondary
                                }
                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 34
                                    Text {
                                        width: parent.width
                                        text: modelData.title || modelData.app
                                        elide: Text.ElideRight
                                        color: Theme.textPrimary
                                        font.family: Design.fontText
                                        font.pixelSize: Design.typeBody
                                    }
                                    Text {
                                        width: parent.width
                                        text: modelData.app
                                        elide: Text.ElideRight
                                        color: Theme.textSecondary
                                        font.family: Design.fontText
                                        font.pixelSize: Design.typeLabel
                                    }
                                }
                            }
                        }
                    }
                }
            }

            HighlightableSurface {
                width: parent.width
                height: Design.minimumTouchTarget
                visible: ScreenPickerService.request?.allowToken === true
                cornerRadius: Design.radiusControl
                selected: ScreenPickerService.rememberChoice
                accessibleName: "Remember this sharing choice"
                onSurfaceActivated: ScreenPickerService.rememberChoice = !ScreenPickerService.rememberChoice

                Text {
                    anchors.centerIn: parent
                    text: ScreenPickerService.rememberChoice ? "Remember this choice  ✓" : "Remember this choice"
                    color: Theme.textPrimary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                }
            }
        }
    }

    Rectangle {
        readonly property bool reviewHere: root.chooserHere && root.candidate !== null
        visible: opacity > 0
        enabled: reviewHere && !ScreenPickerService.closing
        anchors.fill: parent
        color: "transparent"
        opacity: reviewHere && !ScreenPickerService.closing ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Design.reducedMotion ? 0 : Design.motionTravelDuration
                easing.type: Design.motionStandardEasing
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        GlassCard {
            id: reviewCard
            anchors.centerIn: parent
            width: Math.min(560, root.width - Design.space24 * 2)
            height: Math.min(450, root.height - Design.space24 * 2)
            cornerRadius: Design.radiusPanel
            scale: ScreenPickerService.closing ? 0.96 : 1

            Behavior on scale {
                enabled: !Design.reducedMotion
                SpatialSpring {
                    phase: ScreenPickerService.closing ? "exit" : "enter"
                }
            }

            Column {
                anchors.fill: parent
                anchors.margins: Design.space24
                spacing: Design.space12

                Text {
                    width: parent.width
                    text: root.candidate?.type === "window" ? "Share this window" : root.candidate?.type === "region" ? "Share this area" : "Share this display"
                    color: Theme.textPrimary
                    font.family: Design.fontDisplay
                    font.pixelSize: Design.typeTitle
                    font.weight: Font.DemiBold
                }

                Item {
                    width: parent.width
                    height: Math.max(140, reviewCard.height - 285)
                    clip: true

                    Rectangle {
                        anchors.fill: parent
                        radius: Design.radiusControl
                        color: Theme.fillSubtle
                    }

                    SourceThumbnail {
                        id: sourcePreview
                        anchors.fill: parent
                        sourceUrl: root.candidateOutput?.preview || ""
                        active: root.candidate !== null && root.candidate?.type !== "window"
                        placeholderGlyph: root.candidate?.type === "window" ? "window" : "monitor"
                    }

                    Rectangle {
                        visible: sourcePreview.imageReady && root.candidate?.type === "region"
                        x: sourcePreview.x + (sourcePreview.width - sourcePreview.imagePaintedWidth) / 2 + sourcePreview.imagePaintedWidth * (root.candidate?.x || 0) / Math.max(1, root.candidateOutput?.width || 1)
                        y: sourcePreview.y + (sourcePreview.height - sourcePreview.imagePaintedHeight) / 2 + sourcePreview.imagePaintedHeight * (root.candidate?.y || 0) / Math.max(1, root.candidateOutput?.height || 1)
                        width: sourcePreview.imagePaintedWidth * (root.candidate?.width || 0) / Math.max(1, root.candidateOutput?.width || 1)
                        height: sourcePreview.imagePaintedHeight * (root.candidate?.height || 0) / Math.max(1, root.candidateOutput?.height || 1)
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.textPrimary
                    }
                }

                Text {
                    width: parent.width
                    text: root.candidate?.type === "window" ? (root.candidateWindow?.title || root.candidateWindow?.app || "Selected window") : (root.candidateOutput?.name || "Selected display")
                    color: Theme.textPrimary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: root.candidate?.type === "screen" ? "Everything visible on this display can be shared." : root.candidate?.type === "region" ? sourcePreview.imageReady ? "Only the outlined area is shared." : "Only the selected area is shared." : "Only this window is shared. Its content is not shown in the preview."
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeLabel
                    wrapMode: Text.WordWrap
                }

                HighlightableSurface {
                    width: parent.width
                    height: Design.minimumTouchTarget
                    selected: ScreenPickerService.suppressPopupsChoice
                    baseColor: "transparent"
                    cornerRadius: Design.radiusControl
                    accessibleName: "Hide notification popups during this share"
                    onSurfaceActivated: ScreenPickerService.suppressPopupsChoice = !ScreenPickerService.suppressPopupsChoice

                    IslandGlyph {
                        x: Design.space12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18
                        height: 18
                        name: "bellOff"
                        glyphColor: Theme.textSecondary
                    }

                    Text {
                        x: 42
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - x - 38
                        text: "Hide notification popups"
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        elide: Text.ElideRight
                    }

                    IslandGlyph {
                        visible: ScreenPickerService.suppressPopupsChoice
                        anchors.right: parent.right
                        anchors.rightMargin: Design.space12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        height: 16
                        name: "checkmark"
                        glyphColor: Theme.accent
                    }
                }

                Row {
                    anchors.right: parent.right
                    spacing: Design.space8

                    HighlightableSurface {
                        width: 86
                        height: Design.minimumTouchTarget
                        cornerRadius: Design.radiusControl
                        accessibleName: "Back to source selection"
                        onSurfaceActivated: ScreenPickerService.back()

                        Text {
                            anchors.centerIn: parent
                            text: "Back"
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }
                    }

                    HighlightableSurface {
                        width: 100
                        height: Design.minimumTouchTarget
                        selected: true
                        cornerRadius: Design.radiusControl
                        accessibleName: "Start sharing selected source"
                        onSurfaceActivated: ScreenPickerService.confirm()

                        Text {
                            anchors.centerIn: parent
                            text: "Share"
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }

    MouseArea {
        visible: root.regionHere
        anchors.fill: parent
        cursorShape: Qt.CrossCursor
        onPressed: mouse => {
            root.startX = mouse.x;
            root.startY = mouse.y;
            root.cursorX = mouse.x;
            root.cursorY = mouse.y;
            root.dragging = true;
        }
        onPositionChanged: mouse => {
            if (pressed) {
                root.cursorX = mouse.x;
                root.cursorY = mouse.y;
            }
        }
        onReleased: mouse => {
            const x = Math.round(Math.min(root.startX, mouse.x));
            const y = Math.round(Math.min(root.startY, mouse.y));
            const width = Math.round(Math.abs(root.startX - mouse.x));
            const height = Math.round(Math.abs(root.startY - mouse.y));
            root.dragging = false;
            if (width > 3 && height > 3)
                ScreenPickerService.prepare("region", root.screenName, {
                    x,
                    y,
                    width,
                    height
                });
            else
                ScreenPickerService.cancelRegion();
        }
    }

    GlyphButton {
        visible: root.regionHere
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: Design.space24
        glyph: "close"
        accessibleName: "Cancel region selection"
        onActivated: ScreenPickerService.cancelRegion()
    }
}

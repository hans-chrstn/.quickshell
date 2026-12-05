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
        visible: root.chooserHere
        anchors.centerIn: parent
        width: Math.min(640, root.width - Design.space24 * 2)
        height: Math.min(560, root.height - Design.space24 * 2, Math.max(350, 210 + (ScreenPickerService.request?.outputs?.length || 0) * 52 + (ScreenPickerService.request?.windows?.length || 0) * 58))
        cornerRadius: Design.radiusPanel
        scale: ScreenPickerService.closing || !root.chooserHere ? 0.96 : 1
        opacity: ScreenPickerService.closing || !root.chooserHere ? 0 : 1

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
                    text: "Share a screen or window"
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
                height: Math.max(0, parent.height - 130)
                contentWidth: width
                contentHeight: itemColumn.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: itemColumn
                    width: parent.width
                    spacing: Design.space8

                    Repeater {
                        model: ScreenPickerService.request?.outputs || []
                        delegate: Row {
                            required property var modelData
                            width: itemColumn.width
                            height: Design.minimumTouchTarget + Design.space8
                            spacing: Design.space8

                            HighlightableSurface {
                                width: parent.width - regionButton.width - Design.space8
                                height: parent.height
                                cornerRadius: Design.radiusControl
                                accessibleName: "Share " + modelData.name
                                onSurfaceActivated: ScreenPickerService.select("screen", modelData.name)

                                Row {
                                    anchors.fill: parent
                                    anchors.margins: Design.space12
                                    spacing: Design.space12
                                    IslandGlyph {
                                        anchors.verticalCenter: parent.verticalCenter
                                        name: "monitor"
                                        width: 20
                                        height: 20
                                        glyphColor: Theme.textSecondary
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.name
                                        color: Theme.textPrimary
                                        font.family: Design.fontText
                                        font.pixelSize: Design.typeBody
                                    }
                                }
                            }

                            GlyphButton {
                                id: regionButton
                                anchors.verticalCenter: parent.verticalCenter
                                glyph: "crop"
                                accessibleName: "Select region on " + modelData.name
                                onActivated: ScreenPickerService.startRegion(modelData.name)
                            }
                        }
                    }

                    Repeater {
                        model: ScreenPickerService.request?.windows || []
                        delegate: HighlightableSurface {
                            required property var modelData
                            width: itemColumn.width
                            height: Design.minimumTouchTarget + Design.space8
                            cornerRadius: Design.radiusControl
                            accessibleName: "Share " + (modelData.title || modelData.app)
                            onSurfaceActivated: ScreenPickerService.select("window", modelData.id)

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
                cornerRadius: Design.radiusControl
                selected: ScreenPickerService.rememberChoice
                accessibleName: "Remember this sharing choice"
                onSurfaceActivated: ScreenPickerService.rememberChoice = !ScreenPickerService.rememberChoice

                Text {
                    anchors.centerIn: parent
                    text: ScreenPickerService.rememberChoice ? "✓  Remember this choice" : "Remember this choice"
                    color: Theme.textPrimary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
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
                ScreenPickerService.select("region", root.screenName, {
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

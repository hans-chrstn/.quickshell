import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.components.analytics
import qs.components.scrolling
import qs.core
import qs.services.analytics
import qs.services.session
import qs.services.windows
import "../services/windows/AppChoiceModel.js" as AppChoiceModel

PanelWindow {
    id: root

    required property var variantScreen
    property bool optionsOpen: false
    property bool idle: false
    readonly property var appChoices: AppChoiceModel.runningApps(WindowService.windows, 16, true)
    readonly property bool targetingApp: PerformanceOverlayService.targetAppId.length > 0
    readonly property var targetProcess: PerformanceOverlayService.targetProcess
    readonly property var idleMetricIds: {
        const ids = PerformanceOverlayService.metricIds.filter(id => id === "cpu" || id === "memory" || id === "app-fps" || id === "present-interval");
        return ids.length > 0 ? ids : ["cpu", "memory"];
    }
    readonly property color textOutlineColor: PerformanceOverlayService.textColor.r + PerformanceOverlayService.textColor.g + PerformanceOverlayService.textColor.b > 1.5 ? Theme.surfaceDepthEdge : Theme.textPrimary

    IpcHandler {
        target: "performance-overlay-" + root.variantScreen.name

        function previewOptions(): bool {
            if (!root.visible)
                return false;
            root.optionsOpen = true;
            return true;
        }
    }

    screen: variantScreen
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusiveZone: 0
    color: "transparent"
    aboveWindows: true
    focusable: false
    visible: PerformanceOverlayService.enabled && PerformanceOverlayService.screenName === variantScreen.name && !LockController.locked
    WlrLayershell.exclusionMode: ExclusionMode.Ignore

    onOptionsOpenChanged: if (optionsOpen) {
        idle = false;
        WindowService.refresh();
    }
    onVisibleChanged: {
        idle = false;
        if (!visible)
            optionsOpen = false;
    }

    Timer {
        interval: PerformanceOverlayService.idleDelayMs
        running: root.visible && PerformanceOverlayService.fadeWhenIdle && !cardHover.hovered && !root.optionsOpen
        onTriggered: root.idle = true
    }

    mask: Region {
        item: card
    }

    BackgroundEffect.blurRegion: Region {
        item: root.visible && !root.idle ? card : null
        topLeftRadius: card.radius
        topRightRadius: card.radius
        bottomLeftRadius: card.radius
        bottomRightRadius: card.radius
    }

    FrameAnimation {
        running: root.visible && (PerformanceOverlayService.showShellFps || PerformanceOverlayService.showFrameTime)
        onTriggered: PerformanceOverlayService.recordFrameTime(smoothFrameTime)
    }

    Rectangle {
        id: card

        width: Math.min(PerformanceOverlayService.widthPixels, root.width - Design.space16)
        height: Math.min(root.height - Design.space16, (root.optionsOpen ? body.implicitHeight : idleBody.implicitHeight) + Design.space24)
        x: Design.space8 + Math.max(0, root.width - width - Design.space16) * PerformanceOverlayService.positionX
        y: Design.space8 + Math.min(Math.max(0, root.height - height - Design.space16), Math.max(0, root.height - idleBody.implicitHeight - Design.space24 - Design.space16) * PerformanceOverlayService.positionY)
        radius: Design.radiusGrouped
        color: root.optionsOpen ? Theme.glassPanelExpanded : Qt.rgba(Theme.performanceOverlayBackdropBase.r, Theme.performanceOverlayBackdropBase.g, Theme.performanceOverlayBackdropBase.b, root.idle ? PerformanceOverlayService.backdropOpacity : Math.min(0.9, PerformanceOverlayService.backdropOpacity + 0.5))
        border.width: 1
        border.color: root.idle ? Theme.interactionRest : Theme.glassPanelStroke
        clip: true

        HoverHandler {
            id: cardHover
            onHoveredChanged: if (hovered)
                root.idle = false
        }

        Behavior on color {
            ColorAnimation {
                duration: Design.motionAmbientDuration
                easing.type: Design.motionStandardEasing
            }
        }

        Behavior on border.color {
            ColorAnimation {
                duration: Design.motionAmbientDuration
                easing.type: Design.motionStandardEasing
            }
        }

        Behavior on x {
            enabled: !dragHandle.active && !compactDrag.active && !Design.reducedMotion
            NumberAnimation {
                duration: Design.motionControlDuration
                easing.type: Design.motionStandardEasing
            }
        }
        Behavior on y {
            enabled: !dragHandle.active && !compactDrag.active && !Design.reducedMotion
            NumberAnimation {
                duration: Design.motionControlDuration
                easing.type: Design.motionStandardEasing
            }
        }
        TapHandler {
            acceptedButtons: Qt.RightButton
            onTapped: root.optionsOpen = !root.optionsOpen
        }

        ColumnLayout {
            id: body
            visible: root.optionsOpen
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Design.space12
            spacing: Design.space8

            RowLayout {
                Layout.fillWidth: true
                spacing: Design.space4

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40

                    IslandGlyph {
                        x: Design.space4
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18
                        height: 18
                        name: "chart"
                        glyphColor: Theme.textSecondary
                    }

                    Text {
                        x: 30
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - x - Design.space4
                        text: root.targetingApp ? PerformanceOverlayService.targetName : "Resources"
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    DragHandler {
                        id: dragHandle
                        property real startingX: 0
                        property real startingY: 0
                        target: null
                        enabled: !PerformanceOverlayService.positionLocked
                        acceptedButtons: Qt.LeftButton
                        onActiveChanged: if (active) {
                            startingX = PerformanceOverlayService.positionX;
                            startingY = PerformanceOverlayService.positionY;
                        }
                        onTranslationChanged: if (active)
                            PerformanceOverlayService.setPosition(startingX + translation.x / Math.max(1, root.width - card.width - Design.space16), startingY + translation.y / Math.max(1, root.height - card.height - Design.space16))
                    }
                }

                GlyphButton {
                    glyph: "more"
                    primary: root.optionsOpen
                    accessibleName: root.optionsOpen ? "Close performance options" : "Performance options"
                    onActivated: root.optionsOpen = !root.optionsOpen
                }

                GlyphButton {
                    glyph: "close"
                    accessibleName: "Hide performance overlay"
                    onActivated: PerformanceOverlayService.setEnabled(false)
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.targetingApp
                text: root.targetProcess ? "PID " + root.targetProcess.pid : "Waiting for app"
                color: Theme.textSecondary
                font.family: Design.fontMono
                font.pixelSize: Design.typeLabel
                elide: Text.ElideRight
            }

            GridLayout {
                Layout.fillWidth: true
                visible: PerformanceOverlayService.mode === "summary"
                columns: 2
                rowSpacing: Design.space8
                columnSpacing: Design.space12

                Repeater {
                    model: PerformanceOverlayService.mode === "summary" ? PerformanceOverlayService.metricIds : []

                    ColumnLayout {
                        required property string modelData
                        Layout.preferredWidth: Math.max(90, (card.width - Design.space24 - Design.space12) / 2)
                        spacing: Design.space2

                        Text {
                            text: PerformanceOverlayService.metricLabel(parent.modelData)
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeLabel
                        }

                        Text {
                            text: PerformanceOverlayService.metricValue(parent.modelData)
                            color: Theme.textPrimary
                            font.family: Design.fontMono
                            font.pixelSize: Design.typeTitle
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: PerformanceOverlayService.mode === "trends"
                spacing: Design.space4

                Repeater {
                    model: PerformanceOverlayService.mode === "trends" ? PerformanceOverlayService.metricIds : []

                    MetricTrend {
                        required property string modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: implicitHeight
                        graphHeight: valueText === "—" && samples.length === 0 ? 0 : PerformanceOverlayService.graphHeight
                        samples: PerformanceOverlayService.metricSamples(modelData)
                        label: PerformanceOverlayService.metricLabel(modelData)
                        valueText: PerformanceOverlayService.metricValue(modelData)
                        lineColor: modelData === "memory" || modelData === "frame-time" ? Theme.textSecondary : Theme.accent
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.targetingApp && PerformanceOverlayService.showSystemReference
                text: "System  " + (SystemMetricsService.cpuPercent >= 0 ? SystemMetricsService.cpuPercent.toFixed(0) + "% CPU" : "CPU —") + "  ·  " + PerformanceOverlayService.formatMemory(SystemMetricsService.memoryUsedKiB) + " RAM"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeLabel
                elide: Text.ElideRight
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: root.optionsOpen
                spacing: Design.space8

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Theme.separatorQuiet
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Design.space4

                    Text {
                        Layout.fillWidth: true
                        text: "View"
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeLabel
                    }

                    Repeater {
                        model: ["summary", "trends"]

                        HighlightableSurface {
                            required property string modelData
                            Layout.preferredWidth: 76
                            Layout.preferredHeight: 36
                            selected: PerformanceOverlayService.mode === modelData
                            baseColor: "transparent"
                            cornerRadius: Design.radiusControl
                            accessibleName: modelData === "summary" ? "Show numbers" : "Show trends"
                            onSurfaceActivated: PerformanceOverlayService.setMode(modelData)

                            Text {
                                anchors.centerIn: parent
                                text: parent.modelData === "summary" ? "Numbers" : "Graphs"
                                color: Theme.textPrimary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeLabel
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Design.space4

                    Text {
                        Layout.fillWidth: true
                        text: "Display"
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeLabel
                    }

                    Repeater {
                        model: Quickshell.screens

                        HighlightableSurface {
                            required property var modelData
                            Layout.preferredWidth: Math.max(56, displayName.implicitWidth + Design.space16)
                            Layout.preferredHeight: 36
                            selected: PerformanceOverlayService.screenName === modelData.name
                            baseColor: "transparent"
                            cornerRadius: Design.radiusControl
                            accessibleName: "Show performance on " + modelData.name
                            onSurfaceActivated: PerformanceOverlayService.setScreen(modelData.name)

                            Text {
                                id: displayName
                                anchors.centerIn: parent
                                text: parent.modelData.name
                                color: Theme.textPrimary
                                font.family: Design.fontMono
                                font.pixelSize: Design.typeLabel
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: "Resources from"
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeLabel
                    }
                }

                Flickable {
                    id: targetList
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(176, targetItems.implicitHeight)
                    contentWidth: width
                    contentHeight: targetItems.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: MinimalScrollBar {}

                    Column {
                        id: targetItems
                        width: targetList.width
                        spacing: Design.space4

                        HighlightableSurface {
                            width: parent.width
                            height: 40
                            selected: !root.targetingApp
                            baseColor: "transparent"
                            cornerRadius: Design.radiusControl
                            accessibleName: "Track the whole system"
                            onSurfaceActivated: PerformanceOverlayService.setTargetApp("")

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Design.space8
                                anchors.rightMargin: Design.space8
                                spacing: Design.space8

                                IslandGlyph {
                                    Layout.preferredWidth: 22
                                    Layout.preferredHeight: 22
                                    name: "monitor"
                                    glyphColor: Theme.textSecondary
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: "Whole system"
                                    color: Theme.textPrimary
                                    font.family: Design.fontText
                                    font.pixelSize: Design.typeBody
                                }
                            }
                        }

                        Repeater {
                            model: root.appChoices

                            HighlightableSurface {
                                id: targetRow
                                required property var modelData
                                width: targetItems.width
                                height: 44
                                selected: PerformanceOverlayService.targetAppId.toLowerCase() === modelData.id.toLowerCase()
                                baseColor: "transparent"
                                cornerRadius: Design.radiusControl
                                accessibleName: "Track " + modelData.name
                                onSurfaceActivated: PerformanceOverlayService.setTargetApp(modelData.id)

                                AppIdentity {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: Design.space8
                                    anchors.rightMargin: Design.space8
                                    anchors.verticalCenter: parent.verticalCenter
                                    title: targetRow.modelData.name
                                    subtitle: targetRow.modelData.subtitle
                                    icon: targetRow.modelData.icon
                                    iconSize: 22
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: "Lock position"
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeLabel
                    }

                    GlyphButton {
                        glyph: "lock"
                        primary: PerformanceOverlayService.positionLocked
                        accessibleName: PerformanceOverlayService.positionLocked ? "Unlock overlay position" : "Lock overlay position"
                        onActivated: PerformanceOverlayService.setPositionLocked(!PerformanceOverlayService.positionLocked)
                    }
                }
            }
        }

        ColumnLayout {
            id: idleBody
            visible: !root.optionsOpen
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Design.space12
            anchors.rightMargin: Design.space24
            spacing: Math.round(Design.space4 * PerformanceOverlayService.textScale)

            Repeater {
                model: root.idleMetricIds

                ColumnLayout {
                    id: compactMetric
                    required property string modelData
                    Layout.fillWidth: true
                    spacing: Design.space2

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Design.space8

                        Text {
                            Layout.fillWidth: true
                            text: PerformanceOverlayService.metricLabel(compactMetric.modelData)
                            color: PerformanceOverlayService.textColor
                            font.family: Design.fontText
                            font.pixelSize: Math.round(Design.typeLabel * PerformanceOverlayService.textScale)
                            style: PerformanceOverlayService.textOutline ? Text.Outline : Text.Normal
                            styleColor: root.textOutlineColor
                        }

                        Text {
                            text: PerformanceOverlayService.metricValue(compactMetric.modelData)
                            color: PerformanceOverlayService.textColor
                            font.family: Design.fontMono
                            font.pixelSize: Math.round(Design.typeBody * PerformanceOverlayService.textScale)
                            font.weight: PerformanceOverlayService.textBold ? Font.DemiBold : Font.Normal
                            style: PerformanceOverlayService.textOutline ? Text.Outline : Text.Normal
                            styleColor: root.textOutlineColor
                        }
                    }

                    MetricSparkline {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 24
                        visible: PerformanceOverlayService.mode === "trends"
                        samples: PerformanceOverlayService.metricSamples(compactMetric.modelData)
                        lineColor: compactMetric.modelData === "memory" || compactMetric.modelData === "present-interval" ? Theme.textSecondary : Theme.accent
                        showBaseline: false
                        relativeRange: true
                    }
                }
            }

            TapHandler {
                acceptedButtons: Qt.LeftButton
                onTapped: root.optionsOpen = true
            }

            DragHandler {
                id: compactDrag
                property real startingX: 0
                property real startingY: 0
                target: null
                enabled: !PerformanceOverlayService.positionLocked
                acceptedButtons: Qt.LeftButton
                onActiveChanged: if (active) {
                    startingX = PerformanceOverlayService.positionX;
                    startingY = PerformanceOverlayService.positionY;
                }
                onTranslationChanged: if (active)
                    PerformanceOverlayService.setPosition(startingX + translation.x / Math.max(1, root.width - card.width - Design.space16), startingY + translation.y / Math.max(1, root.height - card.height - Design.space16))
            }
        }

        Item {
            width: 20
            height: 32
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: cardHover.hovered && !root.optionsOpen
            Accessible.name: "Drag to resize overlay width"

            Canvas {
                anchors.fill: parent
                onPaint: {
                    const context = getContext("2d");
                    context.reset();
                    context.strokeStyle = Theme.textTertiary;
                    context.lineWidth = 1.4;
                    context.lineCap = "round";
                    for (let index = 0; index < 2; index++) {
                        const offset = index * 4;
                        context.beginPath();
                        context.moveTo(10 + offset, 11);
                        context.lineTo(10 + offset, 21);
                        context.stroke();
                    }
                }
            }

            DragHandler {
                id: resizeHandle
                property real startingWidth: 0
                target: null
                acceptedButtons: Qt.LeftButton
                onActiveChanged: if (active) {
                    startingWidth = PerformanceOverlayService.widthPixels;
                }
                onTranslationChanged: if (active)
                    PerformanceOverlayService.setWidth(startingWidth + translation.x)
            }
        }
    }
}

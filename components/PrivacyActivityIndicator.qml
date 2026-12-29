import QtQuick
import qs.components
import qs.core
import qs.services.audio
import qs.services.capture
import qs.services.privacy

Item {
    id: root

    property bool previewMode: false
    property bool expanded: previewMode
    readonly property bool hovered: hover.hovered
    readonly property bool hasMic: previewMode || PrivacyActivityService.microphoneActive
    readonly property bool hasRecording: !previewMode && PrivacyActivityService.recordingActive
    readonly property bool hasSystemCapture: PrivacyActivityService.systemAudioCaptureActive
    readonly property bool hasCamera: previewMode || PrivacyActivityService.cameraActive
    readonly property bool hasScreenShare: PrivacyActivityService.screenShareActive
    readonly property var visibleDetails: previewMode ? ["Example app · microphone", "Example app · camera"] : PrivacyActivityService.sourceDetails.slice(0, 3)
    readonly property string primaryLabel: previewMode ? "Capture activity" : hasRecording ? "Screen recording" : hasScreenShare ? "Screen sharing" : hasCamera ? "Camera in use" : hasMic ? PrivacyActivityService.microphoneClients.title : "System audio capture"

    width: expanded ? 292 : 42
    height: expanded ? 80 + Math.max(1, visibleDetails.length) * 20 : 42
    visible: previewMode || PrivacyActivityService.visibleActivity
    clip: true

    onVisibleChanged: if (!visible && !previewMode)
        expanded = false

    Behavior on width {
        enabled: !Design.reducedMotion
        SpatialSpring {
            phase: "morph"
        }
    }
    Behavior on height {
        enabled: !Design.reducedMotion
        SpatialSpring {
            phase: "morph"
        }
    }

    GlassPanelSurface {
        anchors.fill: parent
        cornerRadius: root.expanded ? Design.radiusGrouped : 21
        backdropAvailable: true
    }

    IslandGlyph {
        x: 11
        y: 11
        width: 20
        height: 20
        name: root.hasRecording || root.hasScreenShare ? "monitor" : root.hasCamera ? "camera" : root.hasMic ? "microphone" : "volumeHigh"
        glyphColor: Theme.privacy
    }

    Text {
        x: 44
        y: 14
        width: parent.width - x - 12
        visible: root.expanded
        text: root.primaryLabel
        color: Theme.textPrimary
        font.family: Design.fontText
        font.pixelSize: Design.typeBody
        font.weight: Font.DemiBold
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    Repeater {
        model: root.visibleDetails

        Text {
            required property string modelData
            required property int index

            x: 44
            y: 39 + index * 20
            width: root.width - x - 12
            visible: root.expanded
            text: modelData
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeLabel
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }
    }

    GlyphButton {
        x: 44
        y: root.height - 35
        width: 29
        height: 29
        visible: root.expanded && root.hasMic && !root.previewMode
        glyph: AudioService.privacyControl.muted ? "microphone" : "microphoneMuted"
        glyphSize: 16
        accessibleName: AudioService.privacyControl.muted ? "Unmute microphone" : "Mute microphone"
        enabled: AudioService.privacyControl.canControl && !AudioService.privacyControl.busy
        onActivated: AudioService.setPrivacyMuted(!AudioService.privacyControl.muted)
    }

    GlyphButton {
        x: root.hasMic ? 82 : 44
        y: root.height - 35
        width: 29
        height: 29
        visible: root.expanded && root.hasRecording && !root.previewMode
        glyph: "stop"
        glyphSize: 16
        accessibleName: "Stop screen recording"
        onActivated: CaptureService.stop()
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 42
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (root.previewMode)
                return;
            if (mouse.button === Qt.RightButton) {
                root.expanded = false;
                PrivacyActivityService.dismiss();
            } else {
                root.expanded = !root.expanded;
            }
        }
        Accessible.role: Accessible.Button
        Accessible.name: root.expanded ? "Hide privacy activity details; right click to dismiss this activity" : "Show privacy activity; right click to dismiss this activity"
    }
}

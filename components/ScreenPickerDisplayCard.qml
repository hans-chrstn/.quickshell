import QtQuick
import qs.core
import qs.components

Item {
    id: root

    required property var output
    required property int order
    property bool preferred: false
    signal screenRequested(string name)
    signal regionRequested(string name)

    height: width > 420 ? Math.min(390, width * 0.62) : 230

    HighlightableSurface {
        anchors.fill: parent
        cornerRadius: Design.radiusControl
        baseColor: Theme.fillSubtle
        selected: root.preferred
        accessibleName: "Share display " + root.output.name + ", " + root.output.width + " by " + root.output.height
        onSurfaceActivated: root.screenRequested(root.output.name)

        Item {
            anchors.fill: parent
            anchors.margins: Design.space8
            anchors.bottomMargin: 51
            clip: true

            Rectangle {
                anchors.fill: parent
                radius: Design.space8
                color: Theme.overlay
            }

            Image {
                id: previewImage
                anchors.fill: parent
                source: root.output.preview || ""
                visible: status === Image.Ready
                fillMode: Image.PreserveAspectFit
                asynchronous: false
                cache: false
                smooth: true
            }

            IslandGlyph {
                anchors.centerIn: parent
                visible: previewImage.status !== Image.Ready
                name: "monitor"
                width: 38
                height: 38
                glyphColor: Theme.textSecondary
            }

            Text {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.margins: Design.space12
                text: String(root.order).padStart(2, "0")
                color: Theme.textPrimary
                font.family: Design.fontMono
                font.pixelSize: Design.typeLabel
            }
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Design.space12
            anchors.rightMargin: 52
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Design.space8
            spacing: 2

            Text {
                width: parent.width
                text: root.output.name
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeDialogBody
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: root.output.width + " × " + root.output.height
                color: Theme.textSecondary
                font.family: Design.fontMono
                font.pixelSize: Design.typeLabel
            }
        }
    }

    GlyphButton {
        id: regionButton
        anchors.right: parent.right
        anchors.rightMargin: Design.space8
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Design.space8
        glyph: "crop"
        accessibleName: "Choose a region on " + root.output.name
        onActivated: root.regionRequested(root.output.name)
    }

    Text {
        anchors.right: regionButton.left
        anchors.rightMargin: Design.space4
        anchors.verticalCenter: regionButton.verticalCenter
        text: "Region"
        color: Theme.textSecondary
        font.family: Design.fontText
        font.pixelSize: Design.typeLabel
    }
}

import QtQuick
import qs.core

Item {
    id: root

    property url sourceUrl: ""
    property bool active: true
    property string placeholderGlyph: "monitor"
    readonly property bool imageReady: active && image.status === Image.Ready
    readonly property real imagePaintedWidth: image.paintedWidth
    readonly property real imagePaintedHeight: image.paintedHeight

    clip: true

    Image {
        id: image
        anchors.fill: parent
        source: root.active ? root.sourceUrl : ""
        visible: root.imageReady
        fillMode: Image.PreserveAspectFit
        asynchronous: false
        cache: false
        smooth: true
    }

    IslandGlyph {
        anchors.centerIn: parent
        visible: !root.imageReady
        name: root.placeholderGlyph
        width: 38
        height: 38
        glyphColor: Theme.textSecondary
    }
}

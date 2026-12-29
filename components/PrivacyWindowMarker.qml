import QtQuick
import qs.core

Rectangle {
    id: root

    required property string kind

    width: 24
    height: 24
    radius: Design.radiusControl
    color: Theme.alpha(Theme.shadow, 0.78)
    border.color: Theme.separatorStrong

    IslandGlyph {
        anchors.centerIn: parent
        width: 17
        height: 17
        name: root.kind === "camera" ? "camera" : "microphone"
        glyphColor: Theme.privacy
        Accessible.name: root.kind === "camera" ? "This window uses a camera" : "This window uses a microphone"
    }
}

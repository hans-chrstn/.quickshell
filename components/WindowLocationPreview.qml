import QtQuick
import qs.core

Rectangle {
    id: root

    required property var preview
    readonly property var rectangles: Array.isArray(preview) ? preview : preview ? [preview] : []

    width: Design.windowPreviewWidth
    height: Design.windowPreviewHeight
    radius: Design.radiusControl
    color: Theme.fillQuiet
    border.width: 1
    border.color: Theme.separatorStrong
    clip: true

    Repeater {
        model: root.rectangles

        Rectangle {
            required property var modelData

            x: Math.max(2, modelData?.x * root.width || 0)
            y: Math.max(2, modelData?.y * root.height || 0)
            width: Math.max(3, Math.min(root.width - x - 2, modelData?.width * root.width || 0))
            height: Math.max(3, Math.min(root.height - y - 2, modelData?.height * root.height || 0))
            radius: Design.space4
            color: Theme.tint(Theme.accent)
            border.width: 1
            border.color: Theme.accent
        }
    }
}

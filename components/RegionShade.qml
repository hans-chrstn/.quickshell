import QtQuick
import qs.core

Item {
    id: root

    property real selectionX: 0
    property real selectionY: 0
    property real selectionWidth: 0
    property real selectionHeight: 0
    property color shadeColor: Theme.alpha(Theme.envelopeOpaque, 0.48)
    property color outlineColor: Theme.accent

    Rectangle {
        width: parent.width
        height: root.selectionY
        color: root.shadeColor
    }

    Rectangle {
        y: root.selectionY
        width: root.selectionX
        height: root.selectionHeight
        color: root.shadeColor
    }

    Rectangle {
        x: root.selectionX + root.selectionWidth
        y: root.selectionY
        width: Math.max(0, root.width - x)
        height: root.selectionHeight
        color: root.shadeColor
    }

    Rectangle {
        y: root.selectionY + root.selectionHeight
        width: root.width
        height: Math.max(0, root.height - y)
        color: root.shadeColor
    }

    Rectangle {
        x: root.selectionX
        y: root.selectionY
        width: root.selectionWidth
        height: root.selectionHeight
        visible: width > 0 && height > 0
        color: "transparent"
        border.color: root.outlineColor
        border.width: 2
    }
}

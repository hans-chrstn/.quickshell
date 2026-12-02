import QtQuick
import qs.components
import qs.core

Item {
    id: root

    required property var notice
    property int count: 0
    property bool stacked: false
    property bool bodyExpanded: false
    property bool expandedLayout: false
    property bool lockSurface: false
    property bool showSourceOnLock: true
    property bool interactive: true
    readonly property bool hasBody: !lockSurface && String(notice?.message || "").length > 0
    readonly property bool showLockSource: lockSurface && showSourceOnLock && String(notice?.source || "") !== String(notice?.title || "")

    signal activated
    signal removeRequested

    implicitHeight: Math.max(Design.notificationRowHeight, hasBody ? bodyText.y + bodyText.implicitHeight + Design.space8 : Design.notificationRowHeight)
    height: implicitHeight
    clip: true

    Behavior on implicitHeight {
        enabled: !Design.reducedMotion
        SpatialSpring {
            phase: "morph"
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Design.radiusNotification
        color: root.lockSurface ? Theme.notificationLockSurface : pointer.containsMouse ? Theme.fillElevated : Theme.fillSubtle
        border.color: root.lockSurface ? Theme.notificationLockStroke : Theme.separatorQuiet
    }

    AppIcon {
        z: 1
        x: Design.space12
        anchors.verticalCenter: parent.verticalCenter
        name: root.notice.source || root.notice.title
        icon: root.notice.icon || root.notice.source
        iconSize: 32
    }

    Text {
        visible: root.stacked && root.count > 1
        anchors.right: parent.right
        anchors.rightMargin: Design.space12
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Design.space8
        text: root.count
        color: Theme.textSecondary
        font.family: Design.fontMono
        font.pixelSize: Design.typeData
        font.weight: Font.DemiBold
    }

    Text {
        visible: root.showLockSource
        x: 58
        y: Design.space12
        width: parent.width - x - 86
        text: root.notice.source
        color: Theme.textSecondary
        font.family: Design.fontText
        font.pixelSize: Design.typeData
        font.weight: Font.DemiBold
        elide: Text.ElideRight
    }

    Text {
        id: titleText
        x: 58
        y: root.showLockSource ? 33 : root.hasBody ? Design.space12 : (root.height - height) / 2
        width: parent.width - x - (root.expandedLayout && !root.stacked ? 92 : 72)
        text: root.notice.title
        color: Theme.textPrimary
        font.family: Design.fontText
        font.pixelSize: Design.typeNotificationTitle
        font.weight: Font.DemiBold
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    Text {
        id: bodyText
        visible: root.hasBody && !root.lockSurface
        x: titleText.x
        y: 35
        width: parent.width - x - Design.space16
        text: root.lockSurface ? "" : String(root.notice?.message || "")
        color: Theme.textSecondary
        font.family: Design.fontText
        font.pixelSize: Design.typeNotificationBody
        wrapMode: Text.Wrap
        maximumLineCount: root.bodyExpanded ? 100 : 2
        elide: Text.ElideRight
        textFormat: Text.PlainText
    }

    Text {
        x: parent.width - width - (root.expandedLayout && !root.stacked ? 48 : Design.space12)
        y: Design.space12
        text: Qt.formatTime(new Date(root.notice.latestAtMs), "h:mm")
        color: Theme.textSecondary
        font.family: Design.fontMono
        font.pixelSize: Design.typeData
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        scrollGestureEnabled: false
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.activated()
        Accessible.role: Accessible.Button
        Accessible.name: root.stacked ? "Expand " + (root.notice.source || root.notice.title) + " notifications" : "Show " + root.notice.title
    }

    GlyphButton {
        visible: root.expandedLayout && !root.stacked
        x: parent.width - width - Design.space4
        y: Design.space8
        width: 34
        height: 34
        glyph: "close"
        glyphSize: 13
        accessibleName: "Remove " + root.notice.title
        onActivated: root.removeRequested()
    }
}

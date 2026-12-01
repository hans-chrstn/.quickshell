import QtQuick
import qs.components
import qs.core

Item {
    id: root

    required property var group
    property bool expandedLayout: false
    property bool lockSurface: false
    property bool groupExpanded: false
    property string expandedNoticeId: ""
    property real groupReveal: groupExpanded ? 1 : 0
    readonly property bool stacked: group.count > 1 || group.items.length > 1
    readonly property var latest: group.items[0]
    readonly property real revealProgress: Math.max(0, Math.min(1, groupReveal))

    signal groupRequested(string key)
    signal noticeRequested(string id)
    signal removeRequested(string id)
    signal clearGroupRequested(string key)

    clip: true
    implicitHeight: stacked ? (frontCard.height + Design.space12) * (1 - revealProgress) + expandedSurface.height * revealProgress : frontCard.height

    Behavior on groupReveal {
        enabled: !Design.reducedMotion
        SpatialSpring {
            phase: "morph"
        }
    }

    Rectangle {
        visible: root.stacked && root.revealProgress < 0.5
        opacity: 1 - root.revealProgress * 2
        x: Design.space12
        y: Design.space12
        width: parent.width - Design.space24
        height: frontCard.height
        radius: Design.radiusNotification
        color: root.lockSurface ? Theme.notificationLockBack : Theme.fillQuiet
        border.color: root.lockSurface ? Theme.notificationLockStroke : Theme.separatorQuiet
    }

    Rectangle {
        visible: root.stacked && root.revealProgress < 0.5
        opacity: 1 - root.revealProgress * 2
        x: Design.space6
        y: Design.space6
        width: parent.width - Design.space12
        height: frontCard.height
        radius: Design.radiusNotification
        color: root.lockSurface ? Theme.notificationLockBack : Theme.fillSubtle
        border.color: root.lockSurface ? Theme.notificationLockStroke : Theme.separatorQuiet
    }

    NotificationCard {
        id: frontCard
        width: parent.width
        visible: !root.stacked || root.revealProgress < 0.5
        opacity: root.stacked ? 1 - root.revealProgress * 2 : 1
        notice: root.latest
        count: root.group.count
        stacked: root.stacked
        expandedLayout: root.expandedLayout
        lockSurface: root.lockSurface
        interactive: !root.lockSurface || root.stacked
        bodyExpanded: !root.stacked && root.expandedNoticeId === root.latest.id
        onActivated: root.stacked ? root.groupRequested(root.group.key) : root.noticeRequested(root.latest.id)
        onRemoveRequested: root.removeRequested(root.latest.id)
    }

    Item {
        id: expandedSurface
        width: parent.width
        height: header.height + members.implicitHeight
        visible: root.stacked && root.revealProgress > 0.5
        enabled: root.groupExpanded && root.revealProgress > 0.95
        opacity: Math.max(0, root.revealProgress * 2 - 1)
        clip: true

        Item {
            id: header
            width: parent.width
            height: 44

            Text {
                x: Design.space8
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x - (root.lockSurface ? 44 : 92)
                text: root.group.source || root.latest.title
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            GlyphButton {
                x: parent.width - (root.lockSurface ? 40 : 80)
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                height: 36
                glyph: "chevronLeft"
                accessibleName: "Collapse " + (root.group.source || root.latest.title) + " notifications"
                onActivated: root.groupRequested(root.group.key)
            }

            GlyphButton {
                visible: !root.lockSurface
                x: parent.width - 40
                anchors.verticalCenter: parent.verticalCenter
                width: 36
                height: 36
                glyph: "trash"
                accessibleName: "Clear " + (root.group.source || root.latest.title) + " notifications"
                onActivated: root.clearGroupRequested(root.group.key)
            }
        }

        Column {
            id: members
            y: header.height
            width: parent.width
            spacing: Design.space6

            Repeater {
                model: root.stacked && (root.groupExpanded || root.revealProgress > 0.01) ? root.group.items : []

                NotificationCard {
                    required property var modelData
                    width: members.width
                    notice: modelData
                    expandedLayout: root.expandedLayout
                    lockSurface: root.lockSurface
                    showSourceOnLock: false
                    interactive: !root.lockSurface
                    bodyExpanded: root.expandedNoticeId === modelData.id
                    onActivated: root.noticeRequested(modelData.id)
                    onRemoveRequested: root.removeRequested(modelData.id)
                }
            }
        }
    }
}

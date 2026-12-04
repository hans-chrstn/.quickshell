import QtQuick
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.components
import qs.core

Item {
    id: root

    required property var trayItem
    property bool compact: false
    readonly property string itemName: trayItem?.title || trayItem?.tooltipTitle || trayItem?.id || "Application"
    readonly property bool needsAttention: trayItem?.status === Status.NeedsAttention
    signal menuRequested(var trayMenu, string title)

    implicitHeight: 60

    InteractionFrame {
        id: frame
        anchors.fill: parent
        baseColor: "transparent"
        onTriggered: {
            if (root.trayItem?.onlyMenu && root.trayItem?.hasMenu)
                root.menuRequested(root.trayItem.menu, root.itemName);
            else
                root.trayItem?.activate();
        }
        Accessible.name: root.itemName + (root.trayItem?.onlyMenu ? " menu" : "")

        IconImage {
            x: Design.space12
            anchors.verticalCenter: parent.verticalCenter
            width: 32
            height: 32
            source: root.trayItem?.icon || ""
            asynchronous: true
        }

        IslandGlyph {
            visible: !(root.trayItem?.icon || "")
            x: Design.space20
            anchors.verticalCenter: parent.verticalCenter
            width: 17
            height: 17
            name: "apps"
            glyphColor: Theme.textSecondary
        }

        Column {
            x: 56
            visible: !root.compact
            width: parent.width - x - (menuButton.visible ? 58 : Design.space12)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Design.space2

            Text {
                width: parent.width
                text: root.itemName
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                visible: text.length > 0
                text: root.trayItem?.tooltipDescription || ""
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeData
                elide: Text.ElideRight
            }
        }

        Rectangle {
            visible: root.needsAttention
            anchors.right: parent.right
            anchors.rightMargin: root.compact ? Design.space4 : menuButton.visible ? 58 : Design.space12
            anchors.verticalCenter: parent.verticalCenter
            width: Design.space4
            height: Design.space4
            radius: width / 2
            color: Theme.accent
        }
    }

    GlyphButton {
        id: menuButton
        visible: !root.compact && root.trayItem?.hasMenu && !root.trayItem?.onlyMenu
        anchors.right: parent.right
        anchors.rightMargin: Design.space8
        anchors.verticalCenter: parent.verticalCenter
        width: 40
        height: 40
        glyph: "more"
        accessibleName: root.itemName + " menu"
        onActivated: root.menuRequested(root.trayItem.menu, root.itemName)
    }
}

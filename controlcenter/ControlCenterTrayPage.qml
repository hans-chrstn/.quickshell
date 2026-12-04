import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.components
import qs.components.scrolling
import qs.core
import qs.services.controlcenter
import qs.services.tray

FocusScope {
    id: root

    property var trayItems: TrayService.items
    property var menuStack: []
    property var menuTitles: []
    property var activeMenu: null
    property string menuTitle: ""
    readonly property bool menuVisible: activeMenu !== null
    focus: true

    Keys.onEscapePressed: event => {
        if (root.menuStack.length > 1)
            root.menuBack();
        else if (root.menuVisible)
            root.closeMenu();
        else
            ControlCenterService.close();
        event.accepted = true;
    }

    function openMenu(menu, title) {
        if (!menu)
            return;
        menuStack = [menu];
        menuTitles = [title];
        activeMenu = menu;
        menuTitle = title;
    }

    function menuBack() {
        if (menuStack.length <= 1)
            return closeMenu();
        menuStack = menuStack.slice(0, -1);
        menuTitles = menuTitles.slice(0, -1);
        activeMenu = menuStack[menuStack.length - 1];
        menuTitle = menuTitles[menuTitles.length - 1];
        menuList.contentY = 0;
    }

    function closeMenu() {
        activeMenu = null;
        menuStack = [];
        menuTitles = [];
        menuTitle = "";
    }

    onTrayItemsChanged: if (trayItems.length === 0)
        closeMenu()

    Connections {
        target: ControlCenterService

        function onTrayMenuRequested(itemId) {
            const item = root.trayItems.find(candidate => candidate.id === itemId);
            if (item?.hasMenu)
                root.openMenu(item.menu, item.title || item.tooltipTitle || "Application");
        }
    }

    Text {
        x: Design.space20
        y: Design.space20
        text: "Tray"
        color: Theme.textPrimary
        font.family: Design.fontDisplay
        font.pixelSize: Design.typeDisplay
        font.weight: Font.DemiBold
    }

    GlyphButton {
        anchors.right: parent.right
        anchors.rightMargin: Design.space16
        y: Design.space12
        width: 40
        height: 40
        glyph: "close"
        glyphSize: 16
        accessibleName: "Close tray"
        onActivated: ControlCenterService.close()
    }

    Text {
        anchors.centerIn: itemViewport
        visible: root.trayItems.length === 0
        text: "No tray apps"
        color: Theme.textSecondary
        font.family: Design.fontText
        font.pixelSize: Design.typeBody
    }

    Item {
        id: itemViewport
        x: Design.space20
        y: 70
        width: root.menuVisible ? 56 : parent.width - Design.space20 * 2
        height: parent.height - y - Design.space20
        clip: true

        Behavior on width {
            NumberAnimation {
                duration: Design.motionTravelDuration
                easing.type: Design.motionSpatialEasing
            }
        }

        ListView {
            id: trayList
            anchors.fill: parent
            model: root.trayItems
            spacing: Design.space4
            clip: true
            reuseItems: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: MinimalScrollBar {}
            SmoothScrollBehavior {
                target: trayList
            }

            delegate: TrayItemRow {
                required property var modelData
                width: ListView.view.width
                trayItem: modelData
                compact: root.menuVisible
                onMenuRequested: (trayMenu, title) => root.openMenu(trayMenu, title)
            }
        }
    }

    QsMenuOpener {
        id: menuOpener
        menu: root.activeMenu
    }

    Item {
        id: menuArea
        x: root.menuVisible ? 96 : root.width
        y: 70
        width: parent.width - 116
        height: parent.height - y - Design.space20
        opacity: root.menuVisible ? 1 : 0
        visible: opacity > 0
        clip: true

        Behavior on x {
            NumberAnimation {
                duration: Design.motionTravelDuration
                easing.type: Design.motionSpatialEasing
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Design.motionControlDuration
                easing.type: Design.motionStandardEasing
            }
        }

        Rectangle {
            width: 1
            height: parent.height
            color: Theme.separator
        }

        GlyphButton {
            id: backButton
            x: Design.space8
            y: 0
            width: 32
            height: 32
            glyph: "chevronLeft"
            accessibleName: "Back or close tray menu"
            onActivated: root.menuBack()
        }

        Text {
            x: 48
            y: 0
            width: parent.width - x - Design.space8
            height: 32
            text: root.menuTitle
            color: Theme.textPrimary
            font.family: Design.fontText
            font.pixelSize: Design.typeBody
            font.weight: Font.DemiBold
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        ListView {
            id: menuList
            x: Design.space8
            y: 36
            width: parent.width - x
            height: Math.floor((parent.height - y - Design.space8) / 36) * 36
            model: menuOpener.children.values
            clip: true
            reuseItems: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: MinimalScrollBar {}
            SmoothScrollBehavior {
                target: menuList
            }

            delegate: Item {
                required property var modelData
                width: menuList.width
                height: modelData.isSeparator ? 12 : 36

                Rectangle {
                    visible: modelData.isSeparator
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 1
                    color: Theme.separatorQuiet
                }

                HighlightableSurface {
                    visible: !modelData.isSeparator
                    anchors.fill: parent
                    interactive: modelData.enabled
                    baseColor: "transparent"
                    cornerRadius: Design.radiusControl
                    accessibleName: modelData.text
                    onSurfaceActivated: {
                        if (modelData.hasChildren) {
                            root.menuStack = root.menuStack.concat([modelData]);
                            root.menuTitles = root.menuTitles.concat([String(modelData.text || "")]);
                            root.activeMenu = modelData;
                            root.menuTitle = String(modelData.text || "");
                            menuList.contentY = 0;
                        } else {
                            modelData.triggered();
                            root.closeMenu();
                        }
                    }

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: Design.space8
                        anchors.rightMargin: Design.space8
                        spacing: Design.space8

                        IconImage {
                            visible: modelData.icon.length > 0
                            width: 18
                            height: 18
                            anchors.verticalCenter: parent.verticalCenter
                            source: modelData.icon
                        }

                        IslandGlyph {
                            visible: modelData.checkState === Qt.Checked && modelData.icon.length === 0
                            width: 18
                            height: 18
                            anchors.verticalCenter: parent.verticalCenter
                            name: "checkmark"
                        }

                        Text {
                            width: parent.width - x - (modelData.hasChildren ? 26 : 0)
                            height: parent.height
                            text: String(modelData.text || "").replace(/&&/g, "\u0000").replace(/&/g, "").replace(/\u0000/g, "&")
                            color: modelData.enabled ? Theme.textPrimary : Theme.textTertiary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }

                        IslandGlyph {
                            visible: modelData.hasChildren
                            width: 17
                            height: 17
                            anchors.verticalCenter: parent.verticalCenter
                            name: "chevronRight"
                        }
                    }
                }
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import qs.core
import qs.components.menus
import qs.components.scrolling

Popup {
    id: root

    property var actions: []
    property int currentIndex: -1
    property Item returnFocusItem: null
    property bool originRight: true
    property int preferredIndex: -1
    property int maxHeight: 0
    property bool triggering: false
    readonly property bool richActions: actions.some(action => Boolean(action?.icon || action?.subtitle))
    signal actionTriggered(string actionId)

    function firstEnabledIndex() {
        for (let index = 0; index < actions.length; ++index)
            if (actions[index]?.enabled !== false)
                return index;
        return -1;
    }

    function initialIndex() {
        return preferredIndex >= 0 && preferredIndex < actions.length && actions[preferredIndex]?.enabled !== false ? preferredIndex : firstEnabledIndex();
    }

    function revealSelection() {
        const row = actionRepeater.itemAt(currentIndex);
        if (!row)
            return;
        if (row.y < menuScroll.contentY)
            menuScroll.contentY = row.y;
        else if (row.y + row.height > menuScroll.contentY + menuScroll.height)
            menuScroll.contentY = row.y + row.height - menuScroll.height;
    }

    function moveSelection(direction) {
        if (actions.length === 0)
            return;
        let index = currentIndex;
        for (let count = 0; count < actions.length; ++count) {
            index = (index + direction + actions.length) % actions.length;
            if (actions[index]?.enabled !== false) {
                currentIndex = index;
                return;
            }
        }
    }

    function lastEnabledIndex() {
        for (let index = actions.length - 1; index >= 0; --index)
            if (actions[index]?.enabled !== false)
                return index;
        return -1;
    }

    function trigger(index) {
        const action = actions[index];
        if (!action || action.enabled === false || triggering)
            return;
        triggering = true;
        const id = String(action.id || "");
        Qt.callLater(() => {
            root.close();
            root.actionTriggered(id);
        });
    }

    function openFor(sourceItem, localX, localY) {
        if (!sourceItem || !parent || actions.length === 0)
            return false;
        const anchorX = Number.isFinite(localX) ? localX : sourceItem.width;
        const anchorY = Number.isFinite(localY) ? localY : sourceItem.height + 8;
        const point = sourceItem.mapToItem(parent, anchorX, anchorY);
        returnFocusItem = sourceItem;
        currentIndex = initialIndex();
        x = Math.max(8, Math.min(point.x, parent.width - implicitWidth - 8));
        y = Math.max(8, Math.min(point.y, parent.height - implicitHeight - 8));
        originRight = point.x >= x + implicitWidth / 2;
        open();
        return true;
    }

    parent: Overlay.overlay
    modal: true
    dim: false
    focus: true
    padding: 6
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
    implicitWidth: richActions ? 300 : 240
    implicitHeight: Math.min(menuColumn.implicitHeight + topPadding + bottomPadding, maxHeight > 0 ? maxHeight : Infinity)
    transformOrigin: originRight ? Item.TopRight : Item.TopLeft

    onClosed: {
        triggering = false;
        currentIndex = -1;
        if (returnFocusItem)
            returnFocusItem.forceActiveFocus();
        returnFocusItem = null;
    }
    onOpened: {
        currentIndex = initialIndex();
        Qt.callLater(() => {
            contentItem.forceActiveFocus();
            revealSelection();
        });
    }
    onCurrentIndexChanged: Qt.callLater(revealSelection)

    enter: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                from: 0
                to: 1
                duration: Design.motionStateDuration
            }
            NumberAnimation {
                property: "scale"
                from: 0.95
                to: 1
                duration: Design.motionControlDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Design.motionControlCurve
            }
        }
    }
    exit: Transition {
        ParallelAnimation {
            NumberAnimation {
                property: "opacity"
                from: 1
                to: 0
                duration: Design.motionPressDuration
            }
            NumberAnimation {
                property: "scale"
                from: 1
                to: 0.985
                duration: Design.motionPressDuration
                easing.type: Design.motionStandardEasing
            }
        }
    }

    background: Rectangle {
        radius: Design.radiusGrouped
        color: Theme.surfaceRaised
        border.width: 1
        border.color: Theme.glassPanelStroke
    }

    contentItem: Flickable {
        id: menuScroll
        focus: true
        clip: true
        contentWidth: width
        contentHeight: menuColumn.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: MinimalScrollBar {}

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Down) {
                root.moveSelection(1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                root.moveSelection(-1);
                event.accepted = true;
            } else if (event.key === Qt.Key_Home) {
                root.currentIndex = root.firstEnabledIndex();
                event.accepted = true;
            } else if (event.key === Qt.Key_End) {
                root.currentIndex = root.lastEnabledIndex();
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                root.trigger(root.currentIndex);
                event.accepted = true;
            }
        }

        Column {
            id: menuColumn
            width: menuScroll.width

            Repeater {
                id: actionRepeater
                model: root.actions

                ContextMenuItem {
                    required property var modelData
                    required property int index
                    width: menuColumn.width
                    action: modelData
                    highlighted: root.currentIndex === index
                    onHovered: root.currentIndex = index
                    onTriggered: root.trigger(index)
                }
            }
        }
    }
}

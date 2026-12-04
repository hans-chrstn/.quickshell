pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

Singleton {
    id: root

    readonly property var items: SystemTray.items.values
    readonly property int count: items.length
    readonly property int attentionCount: items.filter(item => item.status === Status.NeedsAttention).length

    function snapshot() {
        return {
            count: count,
            attentionCount: attentionCount,
            items: items.map(item => ({
                        id: item.id,
                        title: item.title,
                        status: item.status,
                        hasMenu: item.hasMenu,
                        onlyMenu: item.onlyMenu
                    }))
        };
    }
}

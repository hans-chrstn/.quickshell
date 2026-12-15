import QtQuick
import Quickshell
import Quickshell.Io
import qs.panels
import qs.services.audio
import qs.services.controlcenter

ShellRoot {
    id: root

    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    function presetBarIn(item) {
        if (!item)
            return null;
        if (item.underlined === true && typeof item.selectIndex === "function")
            return item;
        const children = item.children || [];
        for (const child of children) {
            const bar = presetBarIn(child);
            if (bar)
                return bar;
        }
        return presetBarIn(item.item);
    }

    Component.onCompleted: {
        ControlCenterService.openPinnedItem("audio", "DP-1");
        AudioPanelService.selectPage("effects");
        AudioPanelService.selectEffectsSection("presets");
    }

    IpcHandler {
        target: "audio-rail-review"

        function devices(open: bool): bool {
            const bar = root.presetBarIn(rail.contentItem);
            if (!bar)
                return false;
            bar.selectIndex(open ? 1 : 0);
            bar.focusVisible = false;
            return true;
        }

        function keyboardDevices(open: bool): bool {
            const bar = root.presetBarIn(rail.contentItem);
            if (!bar)
                return false;
            bar.selectIndex(open ? 1 : 0);
            bar.focusVisible = true;
            return true;
        }
    }

    RightRailWindow {
        id: rail
        screen: targetScreen
    }
}

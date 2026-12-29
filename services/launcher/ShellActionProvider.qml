pragma Singleton

import QtQuick
import Quickshell
import qs.core
import qs.services.controlcenter
import qs.services.island
import "LauncherIndex.js" as LauncherIndex

LauncherProvider {
    id: root

    providerId: "shell-actions"
    readonly property var catalog: [
        {
            id: "audio",
            title: "Audio",
            subtitle: "Control Centre",
            glyph: "volumeHigh",
            route: "rail",
            keywords: "sound output input mixer effects scenes"
        },
        {
            id: "network",
            title: "Ethernet",
            subtitle: "Control Centre",
            glyph: "ethernet",
            route: "rail",
            keywords: "network internet wired connection"
        },
        {
            id: "bluetooth",
            title: "Bluetooth",
            subtitle: "Control Centre",
            glyph: "bluetooth",
            route: "rail",
            keywords: "devices pairing wireless"
        },
        {
            id: "capture",
            title: "Capture",
            subtitle: "Control Centre",
            glyph: "camera",
            route: "rail",
            keywords: "screenshot screen record region"
        },
        {
            id: "tray",
            title: "Tray",
            subtitle: "Control Centre",
            glyph: "tray",
            route: "rail",
            keywords: "background apps status menu"
        },
        {
            id: "notifications",
            title: "Notifications",
            subtitle: "Top island",
            glyph: "bell",
            route: "island",
            keywords: "history dnd do not disturb"
        },
        {
            id: "media",
            title: "Music player",
            subtitle: "Top island",
            glyph: "music",
            route: "island",
            keywords: "media playback songs"
        }
    ]

    function search(query) {
        const text = String(query || "").trim();
        if (!enabled || text.length < 2)
            return [];
        const found = [];
        for (const item of catalog) {
            if (item.route === "rail" && !ControlCenterService.items.some(entry => entry.id === item.id && entry.enabled))
                continue;
            const score = Math.max(LauncherIndex.fuzzyScore(text, item.title), LauncherIndex.fuzzyScore(text, item.keywords) * 0.5);
            if (score > 0)
                found.push(Object.assign({}, item, {
                    id: "shell:" + item.id,
                    actionId: item.id,
                    providerId: providerId,
                    kind: "shell-action",
                    actions: [],
                    score: score + 80
                }));
        }
        return found;
    }

    function execute(result) {
        const id = String(result?.actionId || "");
        if (result?.route === "rail")
            ControlCenterService.openItem(id, result.screenName);
        else if (result?.route === "island")
            TopIslandCommandService.openRoute(result.screenName, id, false);
    }
}

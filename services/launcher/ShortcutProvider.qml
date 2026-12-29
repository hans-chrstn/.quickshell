pragma Singleton

import QtQuick
import Quickshell
import qs.core
import qs.services.settings
import "../shortcuts"
import "LauncherIndex.js" as LauncherIndex
import "../shortcuts/ShortcutModel.js" as ShortcutModel

LauncherProvider {
    providerId: "shortcuts"

    function search(query) {
        if (!enabled || String(query || "").trim().length < 2)
            return [];
        return ShortcutModel.search(ShortcutExplorerService.items, query, LauncherIndex.fuzzyScore, 8).map(item => ({
                    id: "shortcut:" + item.id,
                    providerId: providerId,
                    kind: "shortcut",
                    title: item.title,
                    subtitle: (item.sequence || "Key unavailable") + (item.submap ? " · " + item.submap : ""),
                    icon: "input-keyboard",
                    glyph: "keyboard",
                    actions: [],
                    score: item.score + 50
                }));
    }

    function execute(result) {
        SettingsService.openCategory("shortcuts", result?.screenName || "");
    }
}

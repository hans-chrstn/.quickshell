pragma Singleton

import QtQuick
import Quickshell
import qs.core
import qs.services.config
import "LauncherQuery.js" as LauncherQuery

LauncherProvider {
    id: root

    providerId: "web-search"

    function search(query) {
        const terms = String(query || "").trim();
        if (!enabled || !terms)
            return [];
        return [
            {
                id: "web:" + terms,
                providerId: providerId,
                kind: "web-search",
                title: terms,
                subtitle: "Search in browser",
                icon: "web-browser",
                glyph: "search",
                actions: [],
                score: 1200
            }
        ];
    }

    function execute(result) {
        const url = LauncherQuery.searchUrl(ConfigService.launcherWebSearchUrl, result?.title);
        if (url)
            Quickshell.execDetached({
                command: ["xdg-open", url]
            });
    }
}

pragma Singleton

import QtQuick
import Quickshell
import qs.core
import "../contexts"
import "LauncherIndex.js" as LauncherIndex

LauncherProvider {
    providerId: "workspace-contexts"

    function search(query) {
        if (!enabled || !String(query || "").trim())
            return [];
        const results = [];
        for (const context of WorkspaceContextService.contexts) {
            const score = Math.max(LauncherIndex.fuzzyScore(query, context.name), LauncherIndex.fuzzyScore(query, "workspace context") * 0.5);
            if (score <= 0)
                continue;
            results.push({
                id: context.id,
                providerId: providerId,
                kind: "workspace-context",
                contextId: context.id,
                title: context.name,
                subtitle: context.placements.length + " windows" + (context.audioSceneId ? " · Audio scene" : ""),
                icon: "preferences-desktop",
                glyph: "window",
                preview: context.placements.filter(placement => placement.preview.width > 0 && placement.preview.height > 0).slice(0, 8).map(placement => placement.preview),
                actions: [],
                score: score + 60
            });
        }
        results.sort((a, b) => b.score - a.score || a.title.localeCompare(b.title));
        return results.slice(0, 8);
    }

    function execute(result) {
        return WorkspaceContextService.activate(result?.contextId || "");
    }
}

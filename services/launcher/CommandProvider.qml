pragma Singleton

import QtQuick
import Quickshell
import qs.core

LauncherProvider {
    id: root

    providerId: "commands"

    function search(query) {
        const command = String(query || "").trim();
        if (!enabled || !command)
            return [];
        return [
            {
                id: "command:" + command,
                providerId: providerId,
                kind: "command",
                title: command,
                subtitle: "Run command",
                icon: "utilities-terminal",
                glyph: "keyboard",
                actions: [],
                score: 1200
            }
        ];
    }

    function execute(result) {
        const command = String(result?.title || "").trim();
        if (command)
            Quickshell.execDetached({
                command: ["sh", "-c", command]
            });
    }
}

pragma Singleton

import QtQuick
import Quickshell
import "../session/GreeterSessions.js" as CommandParser

Singleton {
    id: root

    readonly property bool available: Quickshell.env("QS_FRAME_METRICS_TRACKER_AVAILABLE") === "1" && Quickshell.env("QS_FRAME_METRICS_LAYER_PATH").length > 0 && Quickshell.env("QS_FRAME_METRICS_IMPLICIT_PATH").length > 0

    function command(text) {
        const result = CommandParser.parseCommand(text);
        if (result.error)
            return {
                argv: [],
                error: result.error === "Enter a session command" ? "Enter a command" : result.error
            };
        const home = Quickshell.env("HOME");
        return {
            argv: result.command.map(part => part.startsWith("~/") ? home + part.slice(1) : part),
            error: ""
        };
    }

    function appendUnique(current, value, separator) {
        const parts = String(current || "").split(separator).filter(part => part.length > 0);
        if (!parts.includes(value))
            parts.push(value);
        return parts.join(separator);
    }

    function launch(argv, token, workingDirectory) {
        if (!available)
            return "Frame monitoring is unavailable";
        if (!Array.isArray(argv) || argv.length === 0 || !/^[0-9a-f]{32}$/.test(token))
            return "Invalid launch command";
        const path = Quickshell.env("QS_FRAME_METRICS_LAYER_PATH");
        const implicitPath = Quickshell.env("QS_FRAME_METRICS_IMPLICIT_PATH");
        try {
            Quickshell.execDetached({
                command: argv,
                workingDirectory: String(workingDirectory || ""),
                environment: {
                    QS_FRAME_METRICS_LAUNCH_TOKEN: token,
                    QS_FRAME_METRICS_ENABLED: "1",
                    VK_ADD_LAYER_PATH: appendUnique(Quickshell.env("VK_ADD_LAYER_PATH"), path, ":"),
                    VK_ADD_IMPLICIT_LAYER_PATH: appendUnique(Quickshell.env("VK_ADD_IMPLICIT_LAYER_PATH"), implicitPath, ":"),
                    VK_INSTANCE_LAYERS: appendUnique(Quickshell.env("VK_INSTANCE_LAYERS"), "VK_LAYER_INSPIRE_frame_metrics", ":"),
                    VK_LOADER_LAYERS_ENABLE: appendUnique(Quickshell.env("VK_LOADER_LAYERS_ENABLE"), "VK_LAYER_INSPIRE_frame_metrics", ",")
                }
            });
            return "";
        } catch (error) {
            return String(error);
        }
    }
}

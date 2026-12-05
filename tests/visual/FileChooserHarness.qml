import QtQuick
import Quickshell
import qs.panels
import qs.services.filechooser

ShellRoot {
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null

    Component.onCompleted: {
        if (Quickshell.env("QS_FILECHOOSER_AUTOTEST") !== "1")
            FileChooserService.preview(Quickshell.env("QS_FILECHOOSER_PREVIEW_MODE") || "save", "DP-1");
    }

    Timer {
        running: Quickshell.env("QS_FILECHOOSER_AUTOTEST") === "1"
        interval: 100
        repeat: true
        onTriggered: {
            if (!FileChooserService.active)
                return;
            const mode = FileChooserService.request.mode;
            const path = mode === "save-files" ? "/tmp" : mode === "save" ? "/tmp/inspire-filechooser-test-output.txt" : "/home/jin/.config/quickshell/README.md";
            FileChooserService.finish([path], 0, 0, {});
        }
    }

    FileChooserWindow {
        variantScreen: targetScreen
    }
}

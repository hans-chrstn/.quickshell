import QtQuick
import Quickshell
import qs.panels
import qs.services.screenpicker

ShellRoot {
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null
    readonly property string autotestMode: Quickshell.env("QS_SCREEN_PICKER_AUTOTEST") || ""

    Component.onCompleted: {
        if (autotestMode === "")
            ScreenPickerService.preview("DP-1");
    }

    Timer {
        running: autotestMode !== ""
        repeat: true
        interval: 100
        onTriggered: {
            if (!ScreenPickerService.active)
                return;
            if (autotestMode === "region")
                ScreenPickerService.select("region", "DP-1", {
                    x: 10,
                    y: 20,
                    width: 200,
                    height: 120
                });
            else if (autotestMode === "window")
                ScreenPickerService.select("window", ScreenPickerService.request.windows[0]?.id || "");
            else
                ScreenPickerService.select("screen", "DP-1");
        }
    }

    Timer {
        running: Quickshell.env("QS_SCREEN_PICKER_PREVIEW_REGION") === "1"
        interval: 600
        onTriggered: {
            ScreenPickerService.startRegion("DP-1");
            picker.startX = 220;
            picker.startY = 180;
            picker.cursorX = 930;
            picker.cursorY = 590;
            picker.dragging = true;
        }
    }

    ScreenPickerWindow {
        id: picker
        variantScreen: targetScreen
    }
}

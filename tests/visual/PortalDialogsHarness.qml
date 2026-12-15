import QtQuick
import Quickshell
import qs.panels
import qs.services.portal

ShellRoot {
    readonly property var targetScreen: Quickshell.screens.find(screen => screen.name === "DP-1") || null
    readonly property string kind: Quickshell.env("QS_PORTAL_DIALOG_PREVIEW") || ""

    Component.onCompleted: {
        if (kind.length > 0)
            PortalDialogService.preview(kind, "DP-1");
        if (Quickshell.env("QS_PORTAL_PRINT_PREVIEW_PICKER") === "1")
            pickerTimer.start();
    }

    Timer {
        id: pickerTimer
        interval: 600
        onTriggered: previewWindow.choosingPrintPath = true
    }

    Connections {
        target: PortalDialogService
        function onActiveChanged() {
            if (PortalDialogService.active && String(Quickshell.env("QS_PORTAL_TEST_DECISION") || "").length > 0) {
                decisionTimer.attempts = 0;
                decisionTimer.restart();
            }
        }
    }

    Timer {
        id: decisionTimer
        property int attempts: 0
        interval: Math.max(100, Number(Quickshell.env("QS_PORTAL_TEST_DELAY")) || 500)
        onTriggered: {
            const decision = Quickshell.env("QS_PORTAL_TEST_DECISION");
            if (decision === "wallpaper" && PortalDialogService.request?.kind === "wallpaper") {
                if (!PortalDialogService.applyWallpaper() && ++attempts < 20)
                    restart();
                else if (PortalDialogService.active)
                    PortalDialogService.cancel();
            } else if (decision !== "accept") {
                PortalDialogService.cancel();
            } else if (PortalDialogService.request?.kind === "app-chooser") {
                PortalDialogService.acceptApp();
            } else if (PortalDialogService.request?.kind === "access") {
                PortalDialogService.grant();
            } else if (PortalDialogService.request?.kind === "account") {
                PortalDialogService.shareAccount();
            } else if (PortalDialogService.request?.kind === "dynamic-launcher") {
                PortalDialogService.installLauncher();
            } else if (String(PortalDialogService.request?.kind || "").startsWith("print-")) {
                PortalDialogService.acceptPrint();
            } else {
                PortalDialogService.cancel();
            }
        }
    }

    PanelWindow {
        screen: targetScreen
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        color: "#f5f7fa"
        exclusiveZone: 0
        aboveWindows: true
        focusable: false
        visible: targetScreen && Quickshell.env("QS_PORTAL_BRIGHT_BACKDROP") === "1"
    }

    PortalDialogWindow {
        id: previewWindow
        variantScreen: targetScreen
    }
}

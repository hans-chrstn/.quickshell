import QtQuick
import Quickshell
import Quickshell.Io
import qs.panels
import qs.services.analytics
import qs.services.config
import qs.services.controlcenter
import qs.services.settings
import qs.services.windows

ShellRoot {
    readonly property var performanceOverlayService: PerformanceOverlayService

    Component.onCompleted: {
        ConfigService.setSetting("performanceOverlayScreen", "DP-1");
        ConfigService.setSetting("performanceOverlayEnabled", true);
        WindowService.refresh();
    }

    IpcHandler {
        target: "frame-review"

        function target(appId: string): bool {
            WindowService.refresh();
            return PerformanceOverlayService.setTargetApp(appId);
        }

        function status(): string {
            return JSON.stringify(PerformanceOverlayService.snapshot());
        }

        function settings(): bool {
            ConfigService.setSetting("performanceOverlayEnabled", false);
            if (!ControlCenterService.openItem("settings", "DP-1"))
                return false;
            return SettingsService.openCategory("analytics_performance", "DP-1");
        }

        function overlay(): bool {
            ControlCenterService.close();
            PerformanceOverlayService.setTargetApp("");
            PerformanceOverlayService.setIdleDelay(2000);
            return PerformanceOverlayService.setEnabled(true);
        }

        function idleDelay(milliseconds: int): bool {
            return PerformanceOverlayService.setIdleDelay(milliseconds);
        }

        function style(color: string, scale: real, backdrop: real, outline: bool): bool {
            return PerformanceOverlayService.setTextColor(color) && PerformanceOverlayService.setTextScale(scale) && PerformanceOverlayService.setBackdropOpacity(backdrop) && PerformanceOverlayService.setTextOutline(outline);
        }

        function launch(command: string): string {
            return PerformanceOverlayService.startMonitoredCommand(command);
        }

        function launchApp(appId: string): string {
            return PerformanceOverlayService.startMonitoredApplication(DesktopEntries.byId(appId));
        }

        function windows(): string {
            return JSON.stringify(WindowService.windows.map(window => ({
                        address: window.address,
                        pid: window.pid,
                        title: window.title,
                        appId: window.appId
                    })));
        }

        function recheck(): bool {
            WindowService.refresh();
            PerformanceOverlayService.matchPendingWindow();
            return true;
        }

        function page(): bool {
            return SettingsService.openPage("performance_overlay");
        }
    }

    PerformanceOverlayWindow {
        variantScreen: Quickshell.screens.find(screen => screen.name === "DP-1")
    }

    RightRailWindow {
        screen: Quickshell.screens.find(screen => screen.name === "DP-1")
        focusGrabEnabled: false
    }
}

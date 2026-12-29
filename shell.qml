//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_WAYLAND_DISABLE_WINDOWDECORATION=1

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components.lifecycle
import qs.panels
import qs.services.audio
import qs.services.settings
import qs.services.shell
import qs.services.ipc
import qs.services.config
import qs.services.controlcenter
import qs.services.capture
import qs.services.display
import qs.services.filechooser
import qs.services.portal
import qs.services.screenpicker
import qs.services.privacy
import qs.services.island
import qs.services.launcher
import qs.services.windows
import qs.services.analytics
import qs.services.contexts
import "services/contexts"
import qs.services.notifications
import qs.services.osd
import qs.services.session
import qs.services.wallpaper
import qs.services.wallpaper.projects
import "panels" as LocalPanels

ShellRoot {
    readonly property var audioService: AudioService
    readonly property var audioAutomationService: AudioAutomationService
    readonly property var windowRulesService: WindowRulesService
    readonly property var deviceHandoffService: DeviceHandoffService
    readonly property var performanceOverlayService: PerformanceOverlayService

    readonly property var displayPowerControl: DisplayPowerControlService

    ShellIpc {}

    AudioShortcuts {}

    IslandShortcuts {}

    AudioNotificationBridge {}

    NotificationDaemon {}

    Connections {
        target: CaptureService
        function onHideRequested() {
            ControlCenterService.close();
            TopIslandCommandService.hide(CaptureService.targetScreenName);
        }
        function onRegionPicked(screenName) {
            ControlCenterService.openItem("capture", screenName);
        }
    }

    Connections {
        target: TransientUiCoordinator
        function onCloseAllRequested(reason) {
            LauncherService.close();
            SettingsService.close();
            SessionService.close();
            ControlCenterService.close();
        }
    }

    WallpaperAutomationActivator {}

    LifecycleLoader {
        resourceId: "wallpaper.cache-coordinator"
        owner: "shell"
        restorationSource: "ConfigService and dedicated cache directories"
        classification: "active-only"
        requestedActive: ConfigService.automaticWallpaperCacheCleanup
        retentionReason: requestedActive ? "automatic-cleanup-enabled" : ""
        evictionReason: requestedActive ? "" : "automatic-cleanup-disabled"
        sourceComponent: Component {
            WallpaperCacheCoordinator {}
        }
    }

    GlobalShortcut {
        appid: "new-shell"
        name: "launcher"
        description: "Open the application launcher"
        onPressed: LauncherService.toggle()
    }

    GlobalShortcut {
        appid: "new-shell"
        name: "session"
        description: "Open the session and power menu"
        onPressed: SessionService.toggle()
    }

    GlobalShortcut {
        appid: "new-shell"
        name: "lock"
        description: "Lock the session"
        onPressed: LockController.lock()
    }

    Variants {
        model: Quickshell.screens

        delegate: WallpaperWindow {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: EdgeReserveWindow {
            required property var modelData
            variantScreen: modelData
            edge: "left"
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: EdgeReserveWindow {
            required property var modelData
            variantScreen: modelData
            edge: "bottom"
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: IslandWindow {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: RightRailWindow {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: LocalPanels.CaptureRegionWindow {
            required property var modelData
            screen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: FileChooserWindow {
            required property var modelData
            variantScreen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: PortalDialogWindow {
            required property var modelData
            variantScreen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: DisplayIdentifyWindow {
            required property var modelData
            variantScreen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: WindowFocusCueWindow {
            required property var modelData
            variantScreen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: PrivacyWindowMarkerWindow {
            required property var modelData
            variantScreen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: LocalPanels.PerformanceOverlayWindow {
            required property var modelData
            variantScreen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: ScreenPickerWindow {
            required property var modelData
            variantScreen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: LocalPanels.LockPreviewWindow {
            required property var modelData
            variantScreen: modelData
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: OsdWindow {
            required property var modelData
            screen: modelData
        }
    }
}

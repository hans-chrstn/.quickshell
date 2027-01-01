pragma Singleton

import QtQuick
import Quickshell
import qs.core
import qs.services
import qs.services.audio
import qs.services.bluetooth
import qs.services.capture
import qs.services.network
import qs.services.settings
import qs.services.session
import qs.services.shell
import qs.services.tray
import qs.services.wallpaper.projects

Singleton {
    id: root

    signal trayMenuRequested(string itemId)
    property bool opened: false
    property bool ipcPinned: false
    property bool closing: false
    property bool switchingItem: false
    property string currentItem: ""
    property string targetScreenName: ""
    readonly property var items: [
        {
            id: "audio",
            glyph: "volumeHigh",
            name: "Audio",
            enabled: true,
            preferredWidth: Design.controlAudioBodyWidth,
            preferredHeight: Design.controlAudioBodyHeight,
            pageSource: Qt.resolvedUrl("../../controlcenter/ControlCenterAudioPage.qml"),
            restorationSource: "AudioPanelService and AudioService",
            activate: screenName => AudioPanelService.open(screenName),
            deactivate: () => AudioPanelService.close()
        },
        {
            id: "network",
            glyph: "ethernet",
            name: "Ethernet",
            enabled: NetworkService.backend !== "none" && NetworkService.wiredLinks.length > 0,
            pageSource: Qt.resolvedUrl("../../controlcenter/ControlCenterNetworkPage.qml"),
            restorationSource: "NetworkService"
        },
        {
            id: "bluetooth",
            glyph: "bluetooth",
            name: "Bluetooth",
            enabled: BluetoothService.available,
            pageSource: Qt.resolvedUrl("../../controlcenter/ControlCenterBluetoothPage.qml"),
            restorationSource: "BluetoothService and BlueZ"
        },
        {
            id: "settings",
            glyph: "settings",
            name: "Settings",
            enabled: true,
            pageSource: Qt.resolvedUrl("../../controlcenter/ControlCenterSettingsPage.qml"),
            restorationSource: "SettingsService and ConfigService",
            activate: screenName => SettingsService.open(screenName),
            deactivate: () => SettingsService.close()
        },
        {
            id: "capture",
            glyph: "camera",
            name: "Capture",
            enabled: true,
            pageSource: Qt.resolvedUrl("../../controlcenter/ControlCenterCapturePage.qml"),
            restorationSource: "CaptureService and output capture tools",
            activate: screenName => CaptureService.selectScreen(screenName)
        },
        {
            id: "tray",
            glyph: "tray",
            name: "Tray",
            enabled: true,
            attention: TrayService.attentionCount > 0,
            preferredWidth: 440,
            preferredHeight: Math.min(480, Math.max(380, 94 + TrayService.count * 64)),
            pageSource: Qt.resolvedUrl("../../controlcenter/ControlCenterTrayPage.qml"),
            restorationSource: "SystemTray items"
        },
        {
            id: "power",
            glyph: "power",
            name: "Power",
            enabled: true,
            preferredWidth: 430,
            preferredHeight: 420,
            pageSource: Qt.resolvedUrl("../../controlcenter/ControlCenterPowerPage.qml"),
            restorationSource: "PowerService confirmation state",
            deactivate: () => PowerService.cancel()
        },
        {
            id: "lock",
            glyph: "lock",
            name: "Lock",
            enabled: true
        }
    ]
    readonly property var activeItem: items.find(item => item.id === currentItem) || null

    function openItem(itemId, preferredScreenName, pinned = false) {
        const item = items.find(record => record.id === itemId && record.enabled);
        const screenName = ScreenService.resolve(preferredScreenName || "");
        if (!item || !screenName)
            return false;
        ipcPinned = pinned === true;
        if (item.id === "lock") {
            const locked = LockController.lock();
            if (locked)
                close();
            return locked;
        }
        if (item.id === "power" && currentItem !== "power")
            PowerService.cancel();
        const previous = activeItem;
        switchingItem = true;
        if (item.activate && item.activate(screenName) === false) {
            ipcPinned = false;
            switchingItem = false;
            return false;
        }
        if (item.id !== "settings" && WallpaperEditorService.opened)
            WallpaperEditorService.close();
        if (previous && previous.id !== item.id && previous.deactivate)
            previous.deactivate();
        currentItem = item.id;
        targetScreenName = screenName;
        closing = false;
        opened = true;
        switchingItem = false;
        TransientUiCoordinator.select(screenName, "control-center", item.id);
        return true;
    }

    function openPinnedItem(itemId, preferredScreenName) {
        return openItem(itemId, preferredScreenName, true);
    }

    function openTrayMenu(itemId) {
        const item = TrayService.items.find(candidate => candidate.id === itemId && candidate.hasMenu);
        if (!opened || currentItem !== "tray" || !item)
            return false;
        trayMenuRequested(itemId);
        return true;
    }

    function close() {
        if (!opened || closing)
            return false;
        switchingItem = true;
        if (WallpaperEditorService.opened)
            WallpaperEditorService.close();
        if (activeItem?.deactivate)
            activeItem.deactivate();
        opened = false;
        ipcPinned = false;
        closing = true;
        switchingItem = false;
        TransientUiCoordinator.select(targetScreenName, "control-center", "");
        return true;
    }

    function syncExternalItem(itemId, externalOpened, externalClosing, externalScreenName) {
        if (switchingItem)
            return;
        if (externalOpened) {
            ipcPinned = false;
            currentItem = itemId;
            targetScreenName = externalScreenName;
            closing = false;
            opened = true;
            TransientUiCoordinator.select(targetScreenName, "control-center", itemId);
        } else if (currentItem === itemId && opened) {
            opened = false;
            ipcPinned = false;
            closing = externalClosing;
            TransientUiCoordinator.select(targetScreenName, "control-center", "");
        } else if (!externalClosing && !opened && currentItem === itemId) {
            currentItem = "";
            targetScreenName = "";
            closing = false;
        }
    }

    function snapshot() {
        return {
            opened: opened,
            ipcPinned: ipcPinned,
            closing: closing,
            currentItem: currentItem,
            targetScreenName: targetScreenName,
            availableItems: items.filter(item => item.enabled).map(item => item.id)
        };
    }

    Connections {
        target: WallpaperEditorService
        function onOpenedChanged() {
            if (WallpaperEditorService.opened && (!root.opened || root.currentItem !== "settings" || root.targetScreenName !== WallpaperEditorService.targetScreenName))
                root.openItem("settings", WallpaperEditorService.targetScreenName);
        }
    }

    Connections {
        target: AudioPanelService
        function onOpenedChanged() {
            root.syncExternalItem("audio", AudioPanelService.opened, AudioPanelService.closing, AudioPanelService.targetScreenName);
        }
        function onClosingChanged() {
            root.syncExternalItem("audio", AudioPanelService.opened, AudioPanelService.closing, AudioPanelService.targetScreenName);
        }
        function onTargetScreenNameChanged() {
            root.syncExternalItem("audio", AudioPanelService.opened, AudioPanelService.closing, AudioPanelService.targetScreenName);
        }
    }

    Connections {
        target: SettingsService
        function onOpenedChanged() {
            root.syncExternalItem("settings", SettingsService.opened, SettingsService.closing, SettingsService.targetScreenName);
        }
        function onClosingChanged() {
            root.syncExternalItem("settings", SettingsService.opened, SettingsService.closing, SettingsService.targetScreenName);
        }
        function onTargetScreenNameChanged() {
            root.syncExternalItem("settings", SettingsService.opened, SettingsService.closing, SettingsService.targetScreenName);
        }
    }

    Component.onCompleted: {
        syncExternalItem("audio", AudioPanelService.opened, AudioPanelService.closing, AudioPanelService.targetScreenName);
        syncExternalItem("settings", SettingsService.opened, SettingsService.closing, SettingsService.targetScreenName);
    }
}

pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.components.lifecycle
import qs.services.config

Singleton {
    id: root

    readonly property bool testMode: Quickshell.env("QS_TEST_MODE") === "1"
    property bool syntheticActive: false
    property bool syntheticAvailable: false
    property bool syntheticOnBattery: false
    property real syntheticPercentage: 1
    property var consumers: ({})
    readonly property int consumerCount: Object.keys(consumers).length
    readonly property bool providerRequested: (optionEnabled || consumerCount > 0) && !syntheticActive
    property bool systemServiceAvailable: false
    property bool systemServiceChecked: false

    readonly property bool optionEnabled: ConfigService.experimentalPauseWallpaperOnBattery
    readonly property bool nativeReady: Boolean(provider.item?.ready)
    readonly property bool nativeAvailable: Boolean(provider.item?.available)
    readonly property bool available: syntheticActive ? syntheticAvailable : nativeAvailable
    readonly property bool onBattery: available && (syntheticActive ? syntheticOnBattery : Boolean(provider.item?.onBattery))
    readonly property real percentage: syntheticActive ? syntheticPercentage : nativeAvailable ? Number(provider.item?.percentage) || 0 : 1
    readonly property bool pauseRequested: optionEnabled && available && onBattery

    onProviderRequestedChanged: if (providerRequested)
        serviceProbe.running = true

    Component.onCompleted: if (providerRequested)
        serviceProbe.running = true

    Process {
        id: serviceProbe
        command: [Quickshell.env("QS_BUSCTL_PATH") || "busctl", "--system", "--no-pager", "--no-legend", "list"]
        stdout: StdioCollector {}
        onExited: exitCode => {
            root.systemServiceChecked = true;
            root.systemServiceAvailable = exitCode === 0 && stdout.text.split("\n").some(line => line.trim().split(/\s+/)[0] === "org.freedesktop.UPower");
        }
    }

    LifecycleLoader {
        id: provider
        resourceId: "power.upower-provider"
        owner: "power-state-service"
        restorationSource: "ConfigService and native UPower state"
        classification: "active-only"
        requestedActive: root.providerRequested && root.systemServiceAvailable
        retentionReason: root.consumerCount > 0 ? "visible-status-consumer" : requestedActive ? "battery-policy-enabled" : ""
        evictionReason: requestedActive ? "" : root.syntheticActive ? "synthetic-provider-active" : "battery-policy-disabled"
        source: Qt.resolvedUrl("UPowerStateProvider.qml")
    }

    function setSyntheticState(available, onBattery, percentage) {
        if (!testMode)
            return false;
        syntheticAvailable = Boolean(available);
        syntheticOnBattery = Boolean(onBattery);
        syntheticPercentage = Math.max(0, Math.min(1, Number(percentage) || 0));
        syntheticActive = true;
        return true;
    }

    function setConsumer(id, enabled) {
        const key = String(id || "");
        if (!key)
            return false;
        const next = Object.assign({}, consumers);
        if (enabled)
            next[key] = true;
        else
            delete next[key];
        consumers = next;
        return true;
    }

    function clearSyntheticState() {
        if (!testMode)
            return false;
        syntheticActive = false;
        return true;
    }

    function snapshot() {
        return {
            provider: syntheticActive ? "synthetic" : provider.loaded ? "upower" : "disabled",
            testMode: testMode,
            nativeReady: nativeReady,
            systemServiceChecked: systemServiceChecked,
            systemServiceAvailable: systemServiceAvailable,
            available: available,
            onBattery: onBattery,
            percentage: percentage,
            optionEnabled: optionEnabled,
            pauseRequested: pauseRequested
        };
    }
}

pragma Singleton

import QtQuick
import Quickshell
import qs.components.lifecycle
import "../../core/JsonCopy.js" as JsonCopy

Singleton {
    id: root

    property var consumers: ({})
    readonly property int consumerCount: Object.keys(consumers).length
    readonly property bool providerBusy: providerLoader.item?.busy === true || providerLoader.item?.controlBusy === true
    readonly property bool requested: consumerCount > 0 || providerBusy
    readonly property bool loaded: providerLoader.loaded
    readonly property string state: providerLoader.item?.state || "unloaded"
    readonly property int revision: Number(providerLoader.item?.revision) || 0
    readonly property var capability: providerLoader.item?.capability || ({
            installed: false,
            installation: "none",
            running: false,
            backend: "none",
            eventDriven: true,
            pollingIntervalMs: 0
        })

    signal resultOccurred(var result)

    function setConsumer(resourceId, enabled) {
        const id = String(resourceId || "").trim().slice(0, 192);
        if (id.length === 0)
            return false;
        const requestedValue = enabled === true;
        if (Boolean(consumers[id]) === requestedValue)
            return true;
        const updated = Object.assign({}, consumers);
        if (requestedValue)
            updated[id] = true;
        else
            delete updated[id];
        consumers = updated;
        return true;
    }

    function refresh() {
        return providerLoader.item?.refresh() === true;
    }

    function setBypassed(enabled) {
        if (!providerLoader.item)
            return rejection("provider-unloaded", "Open the Effects page before changing effects.");
        return providerLoader.item.setBypassed(enabled);
    }

    function loadPreset(pipeline, preset) {
        if (!providerLoader.item)
            return rejection("provider-unloaded", "Open the Effects page before loading a preset.");
        return providerLoader.item.loadPreset(pipeline, preset);
    }

    function queryPlugin(id, page, band, channel) {
        if (!providerLoader.item)
            return rejection("provider-unloaded", "Open the Effects page before inspecting an effect.");
        return providerLoader.item.queryPlugin(id, page, band, channel);
    }

    function setPluginProperty(id, propertyName, value) {
        if (!providerLoader.item)
            return rejection("provider-unloaded", "Open the Effects page before changing an effect.");
        return providerLoader.item.setPluginProperty(id, propertyName, value);
    }

    function setSwitch(name, enabled) {
        if (!providerLoader.item)
            return rejection("provider-unloaded", "Open the Effects page before changing EasyEffects controls.");
        return providerLoader.item.setSwitch(name, enabled);
    }

    function addEffect(pipeline, effect) {
        return providerLoader.item?.addEffect(pipeline, effect) || rejection("provider-unloaded", "Open the Effects page before adding an effect.");
    }

    function removeEffect(pipeline, instance) {
        return providerLoader.item?.removeEffect(pipeline, instance) || rejection("provider-unloaded", "Open the Effects page before removing an effect.");
    }

    function moveEffect(pipeline, instance, position) {
        return providerLoader.item?.moveEffect(pipeline, instance, position) || rejection("provider-unloaded", "Open the Effects page before moving an effect.");
    }

    function addExclusion(pipeline, name) {
        return providerLoader.item?.addExclusion(pipeline, name) || rejection("provider-unloaded", "Open the Effects page before excluding an app.");
    }

    function removeExclusion(pipeline, name) {
        return providerLoader.item?.removeExclusion(pipeline, name) || rejection("provider-unloaded", "Open the Effects page before removing an exclusion.");
    }

    function setOutputRoute(value) {
        return providerLoader.item?.setOutputRoute(value) || rejection("provider-unloaded", "Open the Effects page before changing the output route.");
    }

    function setAutoload(pipeline, preset, device) {
        return providerLoader.item?.setAutoload(pipeline, preset, device) || rejection("provider-unloaded", "Open the Effects page before assigning a device preset.");
    }

    function removeAutoload(pipeline, preset, device, route) {
        return providerLoader.item?.removeAutoload(pipeline, preset, device, route) || rejection("provider-unloaded", "Open the Effects page before removing a device preset.");
    }

    function savePreset(pipeline, preset) {
        return providerLoader.item?.savePreset(pipeline, preset) || rejection("provider-unloaded", "Open the Effects page before saving a preset.");
    }

    function effectAction(pipeline, instance, action) {
        return providerLoader.item?.effectAction(pipeline, instance, action) || rejection("provider-unloaded", "Open the Effects page before using effect actions.");
    }

    function effectFile(pipeline, instance, action, path) {
        return providerLoader.item?.effectFile(pipeline, instance, action, path) || rejection("provider-unloaded", "Open the Effects page before using effect files.");
    }

    function rejection(code, message) {
        return {
            accepted: false,
            code: code,
            message: message
        };
    }

    function snapshot() {
        const provider = providerLoader.item?.snapshot() || ({
                state: "unloaded",
                error: "",
                busy: false,
                revision: 0,
                capability: capability,
                nativePath: "",
                flatpakPath: "",
                socketPath: "",
                bypassed: false,
                bypassKnown: false,
                monitoring: false,
                monitoringKnown: false,
                sharing: false,
                sharingKnown: false,
                output: {
                    presets: [],
                    activePreset: "",
                    activePresetKnown: false
                },
                input: {
                    presets: [],
                    activePreset: "",
                    activePresetKnown: false
                },
                chains: {
                    input: [],
                    output: []
                },
                control: {
                    supported: false,
                    ready: false,
                    state: "unloaded",
                    catalog: [],
                    exclusions: {
                        input: [],
                        output: []
                    },
                    outputRouteSupported: false,
                    outputRoute: {
                        followDefault: false,
                        device: ""
                    },
                    autoloadSupported: false,
                    effectActionsSupported: false,
                    effectFilesSupported: false,
                    autoload: {
                        input: [],
                        output: []
                    },
                    busy: false,
                    lastResult: null
                },
                selectedPluginId: "",
                selectedPluginValues: ({}),
                selectedPluginFields: [],
                selectedPluginFieldCount: 0,
                selectedPluginPage: -1,
                selectedPluginBand: -1,
                selectedPluginChannel: "",
                operation: null,
                lastResult: null
            });
        return Object.assign({}, JsonCopy.value(provider), {
            requested: requested,
            loaded: loaded,
            consumerCount: consumerCount,
            consumers: Object.keys(consumers).sort(),
            lifecycle: {
                classification: "active-only",
                recurringWorkWhileUnloaded: false
            }
        });
    }

    LifecycleLoader {
        id: providerLoader

        resourceId: "audio.easyeffects-provider"
        owner: "easyeffects-service"
        restorationSource: "EasyEffects preset files and local server state"
        classification: "active-only"
        requestedActive: root.requested
        usageActive: root.requested
        retentionReason: root.consumerCount > 0 ? "effects-consumers" : root.providerBusy ? "effects-operation" : ""
        evictionReason: root.requested ? "" : "no-effects-consumers"
        sourceComponent: Component {
            EasyEffectsProvider {}
        }
    }

    property Connections providerConnections: Connections {
        target: providerLoader.item
        ignoreUnknownSignals: true

        function onResultOccurred(result) {
            root.resultOccurred(result);
        }
    }
}

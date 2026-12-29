import QtQuick
import Quickshell
import Quickshell.Io
import "EasyEffectsProtocol.js" as EasyEffectsProtocol
import "EasyEffectsChainModel.js" as EasyEffectsChainModel
import "EasyEffectsActionModel.js" as EasyEffectsActionModel

Item {
    id: root

    property string state: "idle"
    property string error: ""
    property int revision: 0
    property int sequence: 0
    property bool busy: false
    property bool nativeInstalled: false
    property string nativePath: ""
    property bool flatpakInstalled: false
    property string flatpakPath: ""
    property bool processRunning: false
    property bool serverReady: false
    property string backend: "none"
    property bool bypassed: false
    property bool bypassKnown: false
    property bool monitoring: false
    property bool monitoringKnown: false
    property bool sharing: false
    property bool sharingKnown: false
    property var outputPresets: []
    property var inputPresets: []
    property var chains: ({
            input: [],
            output: []
        })
    property var configExclusions: ({
            input: [],
            output: []
        })
    property string selectedPluginId: ""
    property var selectedPluginValues: ({})
    property var bandFrequencyCache: ({})
    property var selectedPluginFields: []
    property int selectedPluginFieldCount: 0
    property int selectedPluginPage: -1
    property int selectedPluginBand: -1
    property string selectedPluginChannel: ""
    property var propertyCatalog: ({})
    property string activeOutputPreset: ""
    property string activeInputPreset: ""
    property bool activeOutputPresetKnown: false
    property bool activeInputPresetKnown: false
    property var operation: null
    property var lastResult: null
    property string socketPath: {
        const runtime = String(Quickshell.env("XDG_RUNTIME_DIR") || "").replace(/\/+$/, "");
        return runtime.length > 0 ? runtime + "/EasyEffectsServer" : "";
    }
    readonly property bool cliReady: processRunning && (nativeInstalled || flatpakInstalled)
    readonly property bool controlBusy: control.busy
    readonly property string configHome: String(Quickshell.env("XDG_CONFIG_HOME") || "").replace(/\/+$/, "") || String(Quickshell.env("HOME") || "").replace(/\/+$/, "") + "/.config"
    readonly property var capability: EasyEffectsProtocol.capability(nativeInstalled, flatpakInstalled, serverReady, backend === "cli" && cliReady)

    signal resultOccurred(var result)

    visible: false
    width: 0
    height: 0

    function response(accepted, code, message, extra) {
        return Object.assign({
            accepted: accepted,
            code: code,
            message: message || "",
            sequence: sequence
        }, extra || ({}));
    }

    function publishOperation(changes) {
        operation = Object.assign({}, operation || ({}), changes);
    }

    function clearRuntimeState() {
        serverReady = false;
        bypassKnown = false;
        monitoringKnown = false;
        sharingKnown = false;
        activeOutputPreset = "";
        activeInputPreset = "";
        activeOutputPresetKnown = false;
        activeInputPresetKnown = false;
        selectedPluginValues = ({});
        bandFrequencyCache = ({});
        selectedPluginFields = [];
        selectedPluginFieldCount = 0;
        selectedPluginPage = -1;
    }

    function updateChains(contents) {
        chains = EasyEffectsChainModel.fromConfig(contents);
        bandFrequencyCache = ({});
        configExclusions = EasyEffectsChainModel.exclusionsFromConfig(contents);
        if (selectedPluginId.length > 0 && !findPlugin(selectedPluginId)) {
            selectedPluginId = "";
            selectedPluginValues = ({});
        }
        revision += 1;
    }

    function findPlugin(id) {
        const key = String(id || "");
        const inventory = effectiveChains();
        return inventory.input.concat(inventory.output).find(plugin => plugin.id === key) || null;
    }

    function effectiveChains() {
        if (!control.inventoryReady)
            return chains;
        return {
            input: EasyEffectsChainModel.parsePlugins(control.chains.input.join(","), "input"),
            output: EasyEffectsChainModel.parsePlugins(control.chains.output.join(","), "output")
        };
    }

    function mutateChain(kind, target, value, position) {
        if (busy || !serverReady)
            return response(false, "server-unavailable", "EasyEffects is busy or unavailable.");
        return control.mutate(kind, target, value, position);
    }

    function addEffect(target, effect) {
        return mutateChain("add-effect", target, effect, -1);
    }

    function removeEffect(target, instance) {
        return mutateChain("remove-effect", target, instance, -1);
    }

    function moveEffect(target, instance, position) {
        return mutateChain("move-effect", target, instance, position);
    }

    function addExclusion(target, name) {
        return mutateChain("add-exclusion", target, name, -1);
    }

    function removeExclusion(target, name) {
        return mutateChain("remove-exclusion", target, name, -1);
    }

    function setOutputRoute(value) {
        if (busy || !serverReady)
            return response(false, "server-unavailable", "EasyEffects is busy or unavailable.");
        return control.setOutputRoute(value);
    }

    function setAutoload(pipeline, preset, device) {
        return control.setAutoload(pipeline, preset, device);
    }

    function removeAutoload(pipeline, preset, device, route) {
        return control.removeAutoload(pipeline, preset, device, route);
    }

    function savePreset(pipeline, preset) {
        return control.savePreset(pipeline, preset);
    }

    function effectAction(pipeline, instance, action) {
        return control.effectAction(pipeline, instance, action);
    }

    function effectFile(pipeline, instance, action, path) {
        return control.effectFile(pipeline, instance, action, path);
    }

    function queryPlugin(id, page, band, channel) {
        const plugin = findPlugin(id);
        if (!plugin)
            return response(false, "plugin-unavailable", "The selected effect is no longer in the chain.");
        if (!Array.isArray(propertyCatalog[plugin.pluginId]))
            return response(false, "catalog-unavailable", "Effect controls are loading or unavailable.");
        if (busy || !serverReady)
            return response(false, "server-unavailable", "Effect details are unavailable until EasyEffects is ready.");
        sequence += 1;
        busy = true;
        selectedPluginId = plugin.id;
        selectedPluginValues = ({});
        const equalizerGlobalNames = EasyEffectsChainModel.equalizerGlobalFields(plugin.pluginId).map(field => field.name);
        const allFields = EasyEffectsChainModel.propertyFields(plugin.pluginId, propertyCatalog, band, channel).filter(field => field.name !== "bypass" && !equalizerGlobalNames.includes(field.name));
        const selectedPage = Math.max(0, Math.min(Math.ceil(allFields.length / 12) - 1, Math.trunc(Number(page) || 0)));
        selectedPluginFields = allFields.slice(selectedPage * 12, selectedPage * 12 + 12);
        selectedPluginFieldCount = allFields.length;
        selectedPluginPage = selectedPage;
        selectedPluginBand = Math.trunc(Number(band) || 0);
        selectedPluginChannel = String(channel || "");
        const frequencyCacheKey = plugin.id + "|" + selectedPluginChannel;
        const cachedFrequencies = bandFrequencyCache[frequencyCacheKey] || ({});
        const baselineNames = (plugin.pluginId === "equalizer" ? ["bypass", "splitChannels", "viewLeftChannel"] : plugin.pluginId === "midside_equalizer" ? ["bypass", "splitChannels", "viewMidChannel"] : ["bypass"]).concat(equalizerGlobalNames, EasyEffectsActionModel.quickFields(plugin.pluginId));
        const baselineFields = baselineNames.map(name => EasyEffectsChainModel.propertyField(plugin.pluginId, name, propertyCatalog)).filter(field => field !== null && !selectedPluginFields.some(selected => selected.name === field.name));
        operation = {
            token: sequence,
            kind: "plugin-scan",
            phase: "querying",
            pipeline: plugin.id.split(":")[0],
            plugin: plugin.instance,
            fields: baselineFields.concat(selectedPluginFields),
            fieldIndex: 0,
            values: ({}),
            frequencyCacheKey: frequencyCacheKey,
            cachedFrequencies: cachedFrequencies
        };
        if (!requestNextProperty()) {
            finish(false, "request-unavailable", "Effect details could not be read.");
            return response(false, "request-unavailable", "Effect details could not be read.");
        }
        return response(true, "accepted", "", {
            plugin: plugin.id
        });
    }

    function requestNextProperty() {
        const field = operation?.fields?.[operation.fieldIndex];
        if (!field)
            return false;
        return requestAction("query-property", "querying", field.name, true);
    }

    function setPluginProperty(id, propertyName, value) {
        const plugin = findPlugin(id);
        if (!plugin)
            return response(false, "plugin-unavailable", "The selected effect is no longer in the chain.");
        const bandMatch = String(propertyName).match(/^(left|right|mid|side):band([0-9]{1,2})[A-Za-z]+$/);
        const field = EasyEffectsChainModel.propertyField(plugin.pluginId, propertyName, propertyCatalog, bandMatch ? Number(bandMatch[2]) : undefined, bandMatch ? bandMatch[1] : undefined);
        if (!field)
            return response(false, "property-unavailable", "This effect control is unavailable.");
        const parsed = EasyEffectsChainModel.parseProperty(value, field.type);
        if (!parsed.valid || field.type === "enum" && field.choices.length > 0 && !field.choices.some(choice => choice.value === parsed.value) || field.slider && (parsed.value < field.slider.minimum || parsed.value > field.slider.maximum))
            return response(false, "invalid-value", "Enter a valid value for this effect.");
        if (busy || !serverReady)
            return response(false, "server-unavailable", "EasyEffects is busy or unavailable.");
        sequence += 1;
        busy = true;
        operation = {
            token: sequence,
            kind: "plugin-property",
            phase: "mutating",
            pipeline: plugin.id.split(":")[0],
            plugin: plugin.instance,
            propertyName: field.name,
            valueType: field.type,
            requestedValue: parsed.value
        };
        if (!requestAction("set-property", "mutating", parsed.value, false)) {
            finish(false, "request-unavailable", "The effect change could not start.");
            return response(false, "request-unavailable", "The effect change could not start.");
        }
        return response(true, "accepted", "", {
            plugin: plugin.id,
            propertyName: field.name
        });
    }

    function setSwitch(name, enabled) {
        if (name !== "monitoring" && name !== "sharing")
            return response(false, "invalid-switch", "This EasyEffects control is unavailable.");
        if (typeof enabled !== "boolean")
            return response(false, "invalid-value", "Choose whether the control should be enabled.");
        if (busy || !serverReady)
            return response(false, "server-unavailable", "EasyEffects is busy or unavailable.");
        sequence += 1;
        busy = true;
        operation = {
            token: sequence,
            kind: "switch",
            phase: "mutating",
            switchName: name,
            requestedValue: enabled
        };
        if (!requestAction("set-switch", "mutating", enabled, false)) {
            finish(false, "request-unavailable", "The EasyEffects control could not start.");
            return response(false, "request-unavailable", "The EasyEffects control could not start.");
        }
        return response(true, "accepted", "", {
            switchName: name
        });
    }

    function refresh() {
        if (busy)
            return false;
        sequence += 1;
        busy = true;
        state = "discovering";
        error = "";
        operation = {
            token: sequence,
            kind: "refresh",
            phase: "discovering"
        };
        if (!discovery.refresh()) {
            finish(false, "discovery-unavailable", "EasyEffects discovery could not start.");
            return false;
        }
        return true;
    }

    function setBypassed(enabled) {
        if (typeof enabled !== "boolean")
            return response(false, "invalid-bypass", "Choose whether effects should be bypassed.");
        if (!capability.running)
            return response(false, "effects-unavailable", "EasyEffects is not currently available for control.");
        if (busy)
            return response(false, "busy", "Another effects request is still active.");
        sequence += 1;
        busy = true;
        operation = {
            token: sequence,
            kind: "bypass",
            phase: "mutating",
            requestedBypass: enabled
        };
        if (!requestAction("set-bypass", "mutating", enabled, false)) {
            finish(false, "request-unavailable", "The EasyEffects request could not start.");
            return response(false, "request-unavailable", "The EasyEffects request could not start.");
        }
        return response(true, "accepted", "", {
            requestedBypass: enabled
        });
    }

    function loadPreset(pipelineValue, presetValue) {
        const target = EasyEffectsProtocol.pipeline(pipelineValue);
        const presets = target === "output" ? outputPresets : target === "input" ? inputPresets : [];
        const plan = backend === "local-server" ? EasyEffectsProtocol.loadPlan(target, presetValue, presets, serverReady, busy) : EasyEffectsProtocol.cliLoadPlan(target, presetValue, outputPresets, inputPresets, cliReady, busy);
        if (!plan.accepted)
            return response(false, plan.code, plan.message, {
                pipeline: target,
                preset: String(presetValue || "")
            });
        sequence += 1;
        busy = true;
        operation = {
            token: sequence,
            kind: "preset",
            phase: "mutating",
            pipeline: plan.pipeline,
            preset: plan.preset,
            confirmationCommand: plan.confirmationCommand
        };
        if (!requestAction("load-preset", "mutating", plan.preset, false)) {
            finish(false, "request-unavailable", "The EasyEffects request could not start.");
            return response(false, "request-unavailable", "The EasyEffects request could not start.");
        }
        return response(true, "accepted", "", {
            pipeline: plan.pipeline,
            preset: plan.preset
        });
    }

    function serverCommand(action, value) {
        if (action === "query-bypass")
            return EasyEffectsProtocol.bypassQuery();
        if (action === "set-bypass")
            return EasyEffectsProtocol.bypassMutation(value);
        if (action === "query-preset")
            return EasyEffectsProtocol.activePresetQuery(value);
        if (action === "load-preset")
            return EasyEffectsProtocol.loadPresetMutation(operation?.pipeline, value);
        if (action === "query-property")
            return EasyEffectsProtocol.pluginPropertyCommand("get_property", operation?.pipeline, operation?.plugin, operation?.kind === "plugin-scan" ? value : operation?.propertyName);
        if (action === "set-property")
            return EasyEffectsProtocol.pluginPropertyCommand("set_property", operation?.pipeline, operation?.plugin, operation?.propertyName, value);
        if (action === "query-switch")
            return EasyEffectsProtocol.switchCommand(value);
        if (action === "set-switch")
            return EasyEffectsProtocol.switchCommand(operation?.switchName, value);
        return "";
    }

    function requestAction(action, phase, value, expectResponse) {
        publishOperation({
            phase: phase,
            action: action,
            actionValue: value,
            expectResponse: expectResponse === true
        });
        const token = operation?.token || 0;
        if (backend === "local-server")
            return client.request(serverCommand(action, value), expectResponse === true, token);
        if (backend === "cli") {
            const command = EasyEffectsProtocol.cliCommand(capability.installation, nativePath, flatpakPath, action, value);
            return cliClient.request(command, token);
        }
        return false;
    }

    function retryCurrentAction() {
        return requestAction(String(operation?.action || ""), String(operation?.phase || ""), operation?.actionValue, operation?.expectResponse === true);
    }

    function handleDiscovery(result) {
        if (!busy || operation?.kind !== "refresh")
            return;
        nativeInstalled = result.nativeInstalled === true;
        nativePath = String(result.nativePath || "");
        flatpakInstalled = result.flatpakInstalled === true;
        flatpakPath = String(result.flatpakPath || "");
        processRunning = result.processRunning === true;
        outputPresets = result.outputPresets || [];
        inputPresets = result.inputPresets || [];
        backend = "local-server";
        if (!requestAction("query-bypass", "querying-bypass", null, true))
            finish(false, "request-unavailable", "The EasyEffects request could not start.");
    }

    function handleCompleted(token, responseText) {
        if (!busy || token !== operation?.token)
            return;
        const kind = String(operation.kind || "");
        const phase = String(operation.phase || "");
        if (kind === "plugin-scan") {
            const field = operation.fields[operation.fieldIndex];
            const parsed = EasyEffectsChainModel.parseProperty(responseText, field.type);
            if (parsed.valid)
                publishOperation({
                    values: Object.assign({}, operation.values, {
                        [field.name]: parsed.value
                    })
                });
            if (field.name === "numBands" && parsed.valid && (operation.plugin.startsWith("equalizer#") || operation.plugin.startsWith("midside_equalizer#"))) {
                const count = Math.max(1, Math.min(32, parsed.value));
                const channel = selectedPluginChannel;
                const missing = [];
                for (let index = 0; index < count; index++) {
                    const name = channel + ":band" + index + "Frequency";
                    if (operation.cachedFrequencies[name] === undefined && !operation.fields.some(item => item.name === name))
                        missing.push(EasyEffectsChainModel.propertyField(operation.plugin.split("#")[0], name, propertyCatalog, index, channel));
                }
                publishOperation({
                    fields: operation.fields.concat(missing.filter(item => item !== null))
                });
            }
            publishOperation({
                fieldIndex: operation.fieldIndex + 1
            });
            if (operation.fieldIndex < operation.fields.length) {
                if (!requestNextProperty())
                    finish(false, "request-unavailable", "Effect details could not be read.");
            } else {
                selectedPluginValues = Object.assign({}, operation.cachedFrequencies, operation.values);
                if (operation.plugin.startsWith("equalizer#") || operation.plugin.startsWith("midside_equalizer#")) {
                    const frequencies = Object.assign({}, operation.cachedFrequencies);
                    for (const [name, value] of Object.entries(operation.values)) {
                        if (/^(left|right|mid|side):band[0-9]{1,2}Frequency$/.test(name))
                            frequencies[name] = value;
                    }
                    bandFrequencyCache = Object.assign({}, bandFrequencyCache, {
                        [operation.frequencyCacheKey]: frequencies
                    });
                }
                finish(true, "read", "");
            }
            return;
        }
        if (kind === "plugin-property") {
            if (phase === "mutating") {
                if (!requestAction("query-property", "confirming", operation.propertyName, true))
                    finish(false, "request-unavailable", "The effect change could not be confirmed.");
                return;
            }
            const parsed = EasyEffectsChainModel.parseProperty(responseText, operation.valueType);
            if (!parsed.valid || !EasyEffectsChainModel.sameProperty(parsed.value, operation.requestedValue, operation.valueType)) {
                finish(false, "mismatch", "EasyEffects did not confirm the effect change.");
                return;
            }
            if (selectedPluginId === operation.pipeline + ":" + operation.plugin)
                selectedPluginValues = Object.assign({}, selectedPluginValues, {
                    [operation.propertyName]: parsed.value
                });
            if (/^(left|right|mid|side):band[0-9]{1,2}Frequency$/.test(operation.propertyName)) {
                const key = operation.pipeline + ":" + operation.plugin + "|" + operation.propertyName.split(":")[0];
                bandFrequencyCache = Object.assign({}, bandFrequencyCache, {
                    [key]: Object.assign({}, bandFrequencyCache[key] || ({}), {
                        [operation.propertyName]: parsed.value
                    })
                });
            }
            finish(true, "confirmed", "");
            return;
        }
        if (kind === "switch") {
            if (phase === "mutating") {
                if (!requestAction("query-switch", "confirming", operation.switchName, true))
                    finish(false, "request-unavailable", "The EasyEffects control could not be confirmed.");
                return;
            }
            const parsed = EasyEffectsProtocol.parseBypassResponse(responseText);
            if (!parsed.accepted || parsed.bypassed !== operation.requestedValue) {
                finish(false, "mismatch", "EasyEffects did not confirm the control change.");
                return;
            }
            if (operation.switchName === "monitoring") {
                monitoring = parsed.bypassed;
                monitoringKnown = true;
            } else {
                sharing = parsed.bypassed;
                sharingKnown = true;
            }
            finish(true, "confirmed", "");
            return;
        }
        if (kind === "refresh") {
            if (phase === "querying-bypass") {
                const parsed = EasyEffectsProtocol.parseBypassResponse(responseText);
                if (!parsed.accepted) {
                    finish(false, parsed.code, "EasyEffects returned an invalid bypass state.");
                    return;
                }
                serverReady = backend === "local-server";
                processRunning = true;
                bypassed = parsed.bypassed;
                bypassKnown = true;
                if (!requestAction("query-preset", "querying-output-preset", "output", true))
                    finish(false, "request-unavailable", "The EasyEffects request could not start.");
            } else if (phase === "querying-output-preset") {
                const parsed = EasyEffectsProtocol.parsePresetResponse(responseText);
                if (!parsed.accepted) {
                    finish(false, parsed.code, "EasyEffects returned an invalid output preset.");
                    return;
                }
                activeOutputPreset = parsed.preset;
                activeOutputPresetKnown = true;
                if (!requestAction("query-preset", "querying-input-preset", "input", true))
                    finish(false, "request-unavailable", "The EasyEffects request could not start.");
            } else if (phase === "querying-input-preset") {
                const parsed = EasyEffectsProtocol.parsePresetResponse(responseText);
                if (!parsed.accepted) {
                    finish(false, parsed.code, "EasyEffects returned an invalid input preset.");
                    return;
                }
                activeInputPreset = parsed.preset;
                activeInputPresetKnown = true;
                if (backend === "local-server") {
                    if (!requestAction("query-switch", "querying-monitoring", "monitoring", true))
                        finish(false, "request-unavailable", "The microphone monitoring state could not be read.");
                } else {
                    finish(true, "refreshed", "");
                }
            } else if (phase === "querying-monitoring") {
                const parsed = EasyEffectsProtocol.parseBypassResponse(responseText);
                if (!parsed.accepted) {
                    finish(false, parsed.code, "The microphone monitoring state could not be read.");
                    return;
                }
                monitoring = parsed.bypassed;
                monitoringKnown = true;
                if (!requestAction("query-switch", "querying-sharing", "sharing", true))
                    finish(false, "request-unavailable", "The audio sharing state could not be read.");
            } else if (phase === "querying-sharing") {
                const parsed = EasyEffectsProtocol.parseBypassResponse(responseText);
                if (!parsed.accepted) {
                    finish(false, parsed.code, "The audio sharing state could not be read.");
                    return;
                }
                sharing = parsed.bypassed;
                sharingKnown = true;
                finish(true, "refreshed", "");
            }
            return;
        }
        if (phase === "mutating") {
            const started = kind === "bypass" ? requestAction("query-bypass", "confirming", null, true) : requestAction("query-preset", "confirming", operation.pipeline, true);
            if (!started)
                finish(false, "request-unavailable", "The EasyEffects confirmation request could not start.");
            return;
        }
        if (phase !== "confirming")
            return;
        if (kind === "bypass") {
            const parsed = EasyEffectsProtocol.parseBypassResponse(responseText);
            if (!parsed.accepted || parsed.bypassed !== operation.requestedBypass) {
                if (parsed.accepted) {
                    bypassed = parsed.bypassed;
                    bypassKnown = true;
                }
                finish(false, parsed.accepted ? "mismatch" : parsed.code, "EasyEffects did not confirm the requested bypass state.");
                return;
            }
            bypassed = parsed.bypassed;
            bypassKnown = true;
            finish(true, "confirmed", "");
        } else {
            const confirmation = EasyEffectsProtocol.confirmPreset(operation.preset, responseText);
            if (!confirmation.accepted) {
                if (confirmation.observed.length > 0) {
                    if (operation.pipeline === "output") {
                        activeOutputPreset = confirmation.observed;
                        activeOutputPresetKnown = true;
                    } else {
                        activeInputPreset = confirmation.observed;
                        activeInputPresetKnown = true;
                    }
                }
                finish(false, confirmation.code, "EasyEffects did not confirm the requested preset.");
                return;
            }
            if (operation.pipeline === "output")
                activeOutputPreset = confirmation.observed;
            else
                activeInputPreset = confirmation.observed;
            chainFile.reload();
            if (control.supported && !control.busy)
                control.refresh();
            finish(true, "confirmed", "");
        }
    }

    function handleFailure(token, code, message) {
        if (!busy || token !== operation?.token)
            return;
        if (operation?.kind === "refresh" && backend === "local-server" && cliReady && (code === "server-unavailable" || code === "server-timeout")) {
            serverReady = false;
            backend = "cli";
            if (retryCurrentAction())
                return;
        }
        if (operation?.kind === "refresh" || code === "server-unavailable" || code === "server-timeout")
            clearRuntimeState();
        finish(false, code, message);
    }

    function finish(success, code, message) {
        const completedOperation = operation;
        const result = response(success, code, message, {
            kind: String(completedOperation?.kind || ""),
            pipeline: String(completedOperation?.pipeline || ""),
            preset: String(completedOperation?.preset || ""),
            plugin: String(completedOperation?.plugin || ""),
            propertyName: String(completedOperation?.propertyName || ""),
            switchName: String(completedOperation?.switchName || ""),
            requestedBypass: completedOperation?.requestedBypass
        });
        busy = false;
        operation = null;
        error = success ? "" : message;
        if (!success && completedOperation?.kind === "refresh")
            clearRuntimeState();
        if (success && completedOperation?.kind === "preset")
            bandFrequencyCache = ({});
        if (success) {
            state = capability.running ? "ready" : capability.installed ? "stopped" : "unavailable";
            revision += 1;
        } else if (code === "server-unavailable" || code === "server-timeout") {
            backend = "none";
            state = capability.installed ? "stopped" : "unavailable";
            revision += 1;
        } else {
            state = "degraded";
        }
        lastResult = result;
        resultOccurred(result);
        return result;
    }

    function snapshot() {
        return {
            state: state,
            error: error,
            busy: busy || control.busy,
            revision: revision,
            capability: capability,
            nativePath: nativePath,
            flatpakPath: flatpakPath,
            socketPath: socketPath,
            bypassed: bypassed,
            bypassKnown: bypassKnown,
            monitoring: monitoring,
            monitoringKnown: monitoringKnown,
            sharing: sharing,
            sharingKnown: sharingKnown,
            output: {
                presets: outputPresets.slice(),
                activePreset: activeOutputPreset,
                activePresetKnown: activeOutputPresetKnown
            },
            input: {
                presets: inputPresets.slice(),
                activePreset: activeInputPreset,
                activePresetKnown: activeInputPresetKnown
            },
            chains: effectiveChains(),
            control: {
                supported: control.supported,
                ready: control.inventoryReady,
                state: control.state,
                catalog: control.catalog.slice(),
                exclusions: control.inventoryReady ? {
                    input: control.exclusions.input.slice(),
                    output: control.exclusions.output.slice()
                } : {
                    input: configExclusions.input.slice(),
                    output: configExclusions.output.slice()
                },
                outputRouteSupported: control.outputRouteSupported,
                outputRoute: Object.assign({}, control.outputRoute),
                autoloadSupported: control.autoloadSupported,
                effectActionsSupported: control.effectActionsSupported,
                effectFilesSupported: control.effectFilesSupported,
                autoload: {
                    input: control.autoload.input.slice(),
                    output: control.autoload.output.slice()
                },
                busy: control.busy,
                lastResult: control.lastResult
            },
            selectedPluginId: selectedPluginId,
            selectedPluginValues: Object.assign({}, selectedPluginValues),
            selectedPluginFields: selectedPluginFields.slice(),
            selectedPluginFieldCount: selectedPluginFieldCount,
            selectedPluginPage: selectedPluginPage,
            selectedPluginBand: selectedPluginBand,
            selectedPluginChannel: selectedPluginChannel,
            operation: operation,
            lastResult: lastResult
        };
    }

    EasyEffectsDiscovery {
        id: discovery
        onCompleted: result => root.handleDiscovery(result)
    }

    FileView {
        id: chainFile
        path: root.configHome.length > 0 ? root.configHome + "/easyeffects/db/easyeffectsrc" : ""
        watchChanges: true
        printErrors: false
        onLoaded: root.updateChains(text())
        onFileChanged: reload()
    }

    FileView {
        path: Qt.resolvedUrl("EasyEffectsPropertyCatalog.md").toString().replace(/^file:\/\//, "")
        printErrors: false
        onLoaded: {
            root.propertyCatalog = EasyEffectsChainModel.parsePropertyCatalog(text());
            root.revision += 1;
        }
    }

    EasyEffectsSocketClient {
        id: client
        socketPath: root.socketPath
        onCompleted: (token, command, response) => root.handleCompleted(token, response)
        onFailed: (token, code, message) => root.handleFailure(token, code, message)
    }

    EasyEffectsControlProvider {
        id: control
        socketPath: root.socketPath
        enabled: root.serverReady
        onResultOccurred: result => {
            if (result.accepted && ["effect-action", "effect-file", "add-effect", "remove-effect"].includes(result.kind))
                root.bandFrequencyCache = ({});
            root.resultOccurred(result);
            if (result.kind === "preset-save" && result.accepted)
                Qt.callLater(root.refresh);
        }
    }

    EasyEffectsCliClient {
        id: cliClient
        onCompleted: (token, response) => root.handleCompleted(token, response)
        onFailed: (token, code, message) => root.handleFailure(token, code, message)
    }

    Component.onCompleted: refresh()
}

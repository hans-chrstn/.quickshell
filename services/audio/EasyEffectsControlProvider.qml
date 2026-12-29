import QtQuick
import "EasyEffectsControlModel.js" as ControlModel

Item {
    id: root

    required property string socketPath
    property bool enabled: false
    property bool supported: false
    property bool inventoryReady: false
    property bool busy: false
    property string state: "idle"
    property int sequence: 0
    property var operation: null
    property var catalog: []
    property var chains: ({
            input: [],
            output: []
        })
    property var exclusions: ({
            input: [],
            output: []
        })
    property bool autoloadSupported: false
    property bool effectActionsSupported: false
    property bool effectFilesSupported: false
    property var autoload: ({
            input: [],
            output: []
        })
    property bool outputRouteSupported: false
    property var outputRoute: ({
            followDefault: false,
            device: ""
        })
    property var lastResult: null

    signal resultOccurred(var result)

    visible: false
    width: 0
    height: 0

    function reply(accepted, code, message, extra) {
        return Object.assign({
            accepted: accepted,
            code: code,
            message: message,
            sequence: sequence
        }, extra || ({}));
    }

    function reset() {
        client.reset();
        busy = false;
        supported = false;
        inventoryReady = false;
        state = "idle";
        operation = null;
        catalog = [];
        chains = ({
                input: [],
                output: []
            });
        exclusions = ({
                input: [],
                output: []
            });
        autoloadSupported = false;
        effectActionsSupported = false;
        effectFilesSupported = false;
        autoload = ({
                input: [],
                output: []
            });
        outputRouteSupported = false;
        outputRoute = ({
                followDefault: false,
                device: ""
            });
    }

    function request(command) {
        return client.request(command, true, sequence);
    }

    function refresh() {
        if (!enabled || busy || socketPath.length === 0)
            return false;
        sequence += 1;
        busy = true;
        inventoryReady = false;
        state = "probing";
        operation = {
            kind: "refresh",
            stage: "capability"
        };
        if (!request("qs_capabilities")) {
            reset();
            return false;
        }
        return true;
    }

    function nextRefresh(stage, command) {
        operation = {
            kind: "refresh",
            stage: stage
        };
        if (!request(command))
            fail("request-unavailable", "The EasyEffects controls could not be read.");
    }

    function mutate(kind, target, value, position) {
        if (!supported || !inventoryReady || !enabled)
            return reply(false, "extension-unavailable", "Install and run the patched EasyEffects service to change chains or exclusions.");
        if (busy)
            return reply(false, "busy", "Another EasyEffects control is still active.");
        const command = ControlModel.command(kind, target, value, position);
        if (!command)
            return reply(false, "invalid-request", "This EasyEffects change is invalid.");
        const before = kind.endsWith("exclusion") ? exclusions[target] : chains[target];
        if (!Array.isArray(before))
            return reply(false, "inventory-unavailable", "Refresh the EasyEffects controls first.");
        if ((kind === "remove-effect" || kind === "move-effect" || kind === "remove-exclusion") && !before.includes(value))
            return reply(false, "item-missing", "The selected item is no longer available.");
        sequence += 1;
        busy = true;
        state = "mutating";
        operation = {
            kind: kind,
            stage: "mutating",
            pipeline: target,
            value: value,
            position: position,
            before: before.slice()
        };
        if (!request(command)) {
            fail("request-unavailable", "The EasyEffects change could not start.");
            return reply(false, "request-unavailable", "The EasyEffects change could not start.");
        }
        return reply(true, "accepted", "", {
            kind: kind,
            pipeline: target
        });
    }

    function setOutputRoute(value) {
        if (!supported || !inventoryReady || !enabled || !outputRouteSupported)
            return reply(false, "extension-unavailable", "Output routing requires the updated EasyEffects service.");
        if (busy)
            return reply(false, "busy", "Another EasyEffects control is still active.");
        const command = ControlModel.outputRouteCommand(value);
        if (!command)
            return reply(false, "invalid-request", "Choose an available output device.");
        sequence += 1;
        busy = true;
        state = "mutating";
        operation = {
            kind: "output-route",
            stage: "mutating-route",
            pipeline: "output",
            value: value,
            before: Object.assign({}, outputRoute)
        };
        if (!request(command)) {
            fail("request-unavailable", "The output route could not start.");
            return reply(false, "request-unavailable", "The output route could not start.");
        }
        return reply(true, "accepted", "", {
            kind: "output-route",
            pipeline: "output"
        });
    }

    function setAutoload(pipeline, preset, device, route) {
        if (!supported || !inventoryReady || !autoloadSupported || !enabled)
            return reply(false, "extension-unavailable", "Device preset assignments require the updated EasyEffects service.");
        if (busy)
            return reply(false, "busy", "Another EasyEffects control is still active.");
        const command = ControlModel.autoloadCommand("set", pipeline, preset, device, route);
        if (!command)
            return reply(false, "invalid-request", "Choose a preset and an available device.");
        sequence += 1;
        busy = true;
        state = "mutating";
        operation = {
            kind: "autoload-set",
            stage: "mutating-autoload",
            pipeline: pipeline,
            preset: preset,
            device: device,
            route: ""
        };
        if (!request(command)) {
            fail("request-unavailable", "The device preset could not be assigned.");
            return reply(false, "request-unavailable", "The device preset could not be assigned.");
        }
        return reply(true, "accepted", "", {
            kind: "autoload-set",
            pipeline: pipeline
        });
    }

    function removeAutoload(pipeline, preset, device, route) {
        if (!supported || !inventoryReady || !autoloadSupported || !enabled)
            return reply(false, "extension-unavailable", "Device preset assignments require the updated EasyEffects service.");
        if (busy)
            return reply(false, "busy", "Another EasyEffects control is still active.");
        const command = ControlModel.autoloadCommand("remove", pipeline, preset, device, route);
        if (!command)
            return reply(false, "invalid-request", "The device preset assignment is invalid.");
        sequence += 1;
        busy = true;
        state = "mutating";
        operation = {
            kind: "autoload-remove",
            stage: "mutating-autoload",
            pipeline: pipeline,
            preset: preset,
            device: device,
            route: route
        };
        if (!request(command)) {
            fail("request-unavailable", "The device preset could not be removed.");
            return reply(false, "request-unavailable", "The device preset could not be removed.");
        }
        return reply(true, "accepted", "", {
            kind: "autoload-remove",
            pipeline: pipeline
        });
    }

    function savePreset(pipeline, preset) {
        if (!supported || !inventoryReady || !autoloadSupported || !enabled)
            return reply(false, "extension-unavailable", "Saving presets requires the updated EasyEffects service.");
        if (busy)
            return reply(false, "busy", "Another EasyEffects control is still active.");
        const command = ControlModel.savePresetCommand(pipeline, preset);
        if (!command)
            return reply(false, "invalid-request", "Use a preset name without slashes or control characters.");
        sequence += 1;
        busy = true;
        state = "mutating";
        operation = {
            kind: "preset-save",
            stage: "saving-preset",
            pipeline: pipeline,
            preset: preset
        };
        if (!request(command)) {
            fail("request-unavailable", "The preset could not be saved.");
            return reply(false, "request-unavailable", "The preset could not be saved.");
        }
        return reply(true, "accepted", "", {
            kind: "preset-save",
            pipeline: pipeline,
            preset: preset
        });
    }

    function effectAction(pipeline, instance, action) {
        if (!supported || !inventoryReady || !effectActionsSupported || !enabled)
            return reply(false, "extension-unavailable", "Effect actions require the updated EasyEffects service.");
        if (busy)
            return reply(false, "busy", "Another EasyEffects control is still active.");
        const command = ControlModel.effectActionCommand(pipeline, instance, action);
        if (!command)
            return reply(false, "invalid-request", "This effect action is unavailable.");
        sequence += 1;
        busy = true;
        state = "mutating";
        operation = {
            kind: "effect-action",
            stage: "running-effect-action",
            pipeline: pipeline,
            instance: instance,
            action: action
        };
        if (!request(command)) {
            fail("request-unavailable", "The effect action could not start.");
            return reply(false, "request-unavailable", "The effect action could not start.");
        }
        return reply(true, "accepted", "", {
            kind: "effect-action",
            pipeline: pipeline,
            instance: instance,
            action: action
        });
    }

    function effectFile(pipeline, instance, action, path) {
        if (!supported || !inventoryReady || !effectFilesSupported || !enabled)
            return reply(false, "extension-unavailable", "Effect file actions require the updated EasyEffects service.");
        if (busy)
            return reply(false, "busy", "Another EasyEffects control is still active.");
        const command = ControlModel.effectFileCommand(pipeline, instance, action, path);
        if (!command)
            return reply(false, "invalid-request", "Choose a supported local file for this effect.");
        sequence += 1;
        busy = true;
        state = "mutating";
        operation = {
            kind: "effect-file",
            stage: "running-effect-file",
            pipeline: pipeline,
            instance: instance,
            action: action
        };
        if (!request(command)) {
            fail("request-unavailable", "The effect file action could not start.");
            return reply(false, "request-unavailable", "The effect file action could not start.");
        }
        return reply(true, "accepted", "", {
            kind: "effect-file",
            pipeline: pipeline,
            instance: instance,
            action: action
        });
    }

    function finish(accepted, code, message) {
        const previous = operation;
        const result = reply(accepted, code, message, {
            kind: previous?.kind || "",
            pipeline: previous?.pipeline || "",
            value: previous?.value || "",
            instance: previous?.expected || previous?.instance || "",
            action: previous?.action || "",
            preset: previous?.preset || "",
            device: previous?.device || ""
        });
        busy = false;
        operation = null;
        state = supported ? accepted ? "ready" : "degraded" : "unsupported";
        lastResult = result;
        if (previous?.kind !== "refresh")
            resultOccurred(result);
        if (!accepted && previous?.kind !== "refresh" && supported && enabled)
            resync.restart();
    }

    function fail(code, message) {
        if (!busy)
            return;
        if (operation?.kind === "refresh" && operation?.stage === "capability") {
            busy = false;
            supported = false;
            inventoryReady = false;
            state = "unsupported";
            operation = null;
            return;
        }
        finish(false, code, message);
    }

    function handleCompleted(token, responseText) {
        if (!busy || token !== sequence)
            return;
        const current = operation;
        if (current.kind === "refresh") {
            if (current.stage === "capability") {
                const capability = ControlModel.parseResponse(responseText);
                if (capability.code !== "capability") {
                    fail("extension-unavailable", "The EasyEffects control extension is unavailable.");
                    return;
                }
                supported = true;
                effectActionsSupported = capability.payload.split(",").includes("effect-actions");
                effectFilesSupported = capability.payload.split(",").includes("effect-files");
                nextRefresh("catalog", "qs_effect_catalog");
                return;
            }
            if (current.stage === "output-route") {
                const parsedRoute = ControlModel.parseOutputRoute(responseText);
                if (parsedRoute.accepted) {
                    outputRouteSupported = true;
                    outputRoute = {
                        followDefault: parsedRoute.followDefault,
                        device: parsedRoute.device
                    };
                } else {
                    outputRouteSupported = false;
                }
                nextRefresh("autoload-input", "qs_autoload_list:input");
                return;
            }
            if (current.stage === "autoload-input" || current.stage === "autoload-output") {
                const parsedAutoload = ControlModel.parseAutoloadList(responseText);
                if (!parsedAutoload.accepted) {
                    autoloadSupported = false;
                    inventoryReady = true;
                    finish(true, "refreshed", "");
                    return;
                }
                const pipeline = current.stage === "autoload-input" ? "input" : "output";
                autoload = Object.assign({}, autoload, {
                    [pipeline]: parsedAutoload.items
                });
                if (pipeline === "input")
                    nextRefresh("autoload-output", "qs_autoload_list:output");
                else {
                    autoloadSupported = true;
                    inventoryReady = true;
                    finish(true, "refreshed", "");
                }
                return;
            }
            const listKind = current.stage === "catalog" ? "catalog" : current.stage.startsWith("effects") ? "effects" : "exclusions";
            const parsed = ControlModel.parseList(responseText, listKind);
            if (!parsed.accepted) {
                fail(parsed.code, "EasyEffects returned an invalid control list.");
                return;
            }
            if (current.stage === "catalog") {
                catalog = parsed.items;
                nextRefresh("effects-input", "qs_effect_list:input");
            } else if (current.stage === "effects-input") {
                chains = Object.assign({}, chains, {
                    input: parsed.items
                });
                nextRefresh("effects-output", "qs_effect_list:output");
            } else if (current.stage === "effects-output") {
                chains = Object.assign({}, chains, {
                    output: parsed.items
                });
                nextRefresh("exclusions-input", "qs_exclusion_list:input");
            } else if (current.stage === "exclusions-input") {
                exclusions = Object.assign({}, exclusions, {
                    input: parsed.items
                });
                nextRefresh("exclusions-output", "qs_exclusion_list:output");
            } else {
                exclusions = Object.assign({}, exclusions, {
                    output: parsed.items
                });
                nextRefresh("output-route", "qs_output_route");
            }
            return;
        }
        if (current.stage === "running-effect-action" || current.stage === "running-effect-file") {
            const result = ControlModel.parseResponse(responseText);
            const confirmed = result.accepted && result.code === "ok" && result.payload === current.action;
            finish(confirmed, confirmed ? "confirmed" : result.code, confirmed ? "" : result.accepted ? "EasyEffects did not confirm the action." : "EasyEffects could not complete the effect action.");
            return;
        }
        if (current.stage === "mutating-route") {
            const result = ControlModel.parseResponse(responseText);
            if (!result.accepted || result.code !== "ok") {
                fail(result.code, "EasyEffects rejected the output route.");
                return;
            }
            operation = Object.assign({}, current, {
                stage: "confirming-route"
            });
            if (!request("qs_output_route"))
                fail("request-unavailable", "The output route could not be confirmed.");
            return;
        }
        if (current.stage === "mutating-autoload") {
            const result = ControlModel.parseResponse(responseText);
            if (!result.accepted || result.code !== "ok") {
                fail(result.code, "EasyEffects rejected the device preset change.");
                return;
            }
            operation = Object.assign({}, current, {
                stage: "confirming-autoload"
            });
            if (!request("qs_autoload_list:" + current.pipeline))
                fail("request-unavailable", "The device preset could not be confirmed.");
            return;
        }
        if (current.stage === "saving-preset") {
            const result = ControlModel.parseResponse(responseText);
            if (!result.accepted || result.code !== "ok") {
                fail(result.code, result.code === "preset-exists" ? "A preset with this name already exists." : "EasyEffects could not save the preset.");
                return;
            }
            finish(true, "confirmed", "");
            return;
        }
        if (current.stage === "confirming-autoload") {
            const parsed = ControlModel.parseAutoloadList(responseText);
            if (!parsed.accepted) {
                fail(parsed.code, "EasyEffects returned an invalid device preset list.");
                return;
            }
            const matched = parsed.items.some(item => item.device === current.device && item.preset === current.preset && (current.kind === "autoload-set" || item.route === current.route));
            if (matched !== (current.kind === "autoload-set")) {
                fail("mismatch", "EasyEffects did not confirm the device preset change.");
                return;
            }
            autoload = Object.assign({}, autoload, {
                [current.pipeline]: parsed.items
            });
            finish(true, "confirmed", "");
            return;
        }
        if (current.stage === "confirming-route") {
            const route = ControlModel.parseOutputRoute(responseText);
            if (!route.accepted || route.followDefault !== (current.value === "default") || current.value !== "default" && route.device !== current.value) {
                fail("mismatch", "EasyEffects did not confirm the output route.");
                return;
            }
            outputRoute = {
                followDefault: route.followDefault,
                device: route.device
            };
            finish(true, "confirmed", "");
            return;
        }
        if (current.stage === "mutating") {
            const result = ControlModel.parseResponse(responseText);
            if (!result.accepted || result.code !== "ok") {
                fail(result.code, "EasyEffects rejected the change.");
                return;
            }
            const expected = current.kind === "add-effect" ? result.payload : current.value;
            operation = Object.assign({}, current, {
                stage: "confirming",
                expected: expected
            });
            const listKind = current.kind.endsWith("exclusion") ? "list-exclusions" : "list-effects";
            if (!request(ControlModel.command(listKind, current.pipeline)))
                fail("request-unavailable", "The EasyEffects change could not be confirmed.");
            return;
        }
        const listKind = current.kind.endsWith("exclusion") ? "exclusions" : "effects";
        const parsed = ControlModel.parseList(responseText, listKind);
        if (!parsed.accepted || !ControlModel.containsExpected(current.kind, current.before, parsed.items, current.expected, current.position)) {
            fail(parsed.accepted ? "mismatch" : parsed.code, "EasyEffects did not confirm the change.");
            return;
        }
        if (listKind === "exclusions")
            exclusions = Object.assign({}, exclusions, {
                [current.pipeline]: parsed.items
            });
        else
            chains = Object.assign({}, chains, {
                [current.pipeline]: parsed.items
            });
        finish(true, "confirmed", "");
    }

    onEnabledChanged: if (enabled)
        refresh()
    else
        reset()

    EasyEffectsSocketClient {
        id: client
        socketPath: root.socketPath
        maxResponseLength: 196608
        onCompleted: (token, command, response) => root.handleCompleted(token, response)
        onFailed: (token, code, message) => root.fail(code, message)
    }

    Timer {
        id: resync
        interval: 0
        onTriggered: root.refresh()
    }

    Component.onCompleted: if (enabled)
        refresh()
}

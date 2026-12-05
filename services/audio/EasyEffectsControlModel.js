.pragma library

function pipeline(value) {
    return value === "input" || value === "output" ? value : "";
}

function instance(value) {
    const text = String(value || "");
    return /^[a-z][a-z0-9_]{0,63}#[0-9]{1,3}$/.test(text) ? text : "";
}

function effect(value) {
    const text = String(value || "");
    return /^[a-z][a-z0-9_]{0,63}$/.test(text) ? text : "";
}

function exclusion(value) {
    const text = String(value || "");
    if (text.length === 0 || text.length > 128 || text !== text.trim() || /[\x00-\x1f\x7f]/.test(text))
        return "";
    return text;
}

function command(kind, target, value, position) {
    const pipe = pipeline(target);
    if (!pipe)
        return "";
    if (kind === "list-effects")
        return "qs_effect_list:" + pipe;
    if (kind === "list-exclusions")
        return "qs_exclusion_list:" + pipe;
    if (kind === "add-effect") {
        const id = effect(value);
        return id ? "qs_effect_add:" + pipe + ":" + id : "";
    }
    if (kind === "remove-effect" || kind === "move-effect") {
        const id = instance(value);
        if (!id)
            return "";
        if (kind === "remove-effect")
            return "qs_effect_remove:" + pipe + ":" + id;
        const index = Number(position);
        return Number.isInteger(index) && index >= 0 && index < 64 ? "qs_effect_move:" + pipe + ":" + id + ":" + index : "";
    }
    if (kind === "add-exclusion" || kind === "remove-exclusion") {
        const name = exclusion(value);
        if (!name)
            return "";
        return "qs_exclusion_" + (kind === "add-exclusion" ? "add" : "remove") + ":" + pipe + ":" + encodeURIComponent(name);
    }
    return "";
}

function outputRouteCommand(value) {
    if (value === "default")
        return "qs_output_follow:1";
    const name = String(value || "");
    if (name.length === 0 || name.length > 256 || name !== name.trim() || /[\x00-\x1f\x7f]/.test(name))
        return "";
    return "qs_output_target:" + encodeURIComponent(name);
}

function parseOutputRoute(value) {
    const parsed = parseResponse(value);
    if (!parsed.accepted || parsed.code !== "ok")
        return {
            accepted: false,
            code: parsed.code,
            followDefault: false,
            device: ""
        };
    const match = /^([01]):(.*)$/.exec(parsed.payload);
    if (!match)
        return {
            accepted: false,
            code: "invalid-response",
            followDefault: false,
            device: ""
        };
    try {
        const device = decodeURIComponent(match[2]);
        if (device.length > 256 || /[\x00-\x1f\x7f]/.test(device))
            throw new Error("Invalid output device");
        return {
            accepted: true,
            code: "ok",
            followDefault: match[1] === "1",
            device: device
        };
    } catch (error) {
        return {
            accepted: false,
            code: "invalid-response",
            followDefault: false,
            device: ""
        };
    }
}

function parseResponse(value) {
    const text = String(value || "").trim();
    if (text === "qs-ee-v1:chain,exclusions")
        return {
            accepted: true,
            code: "capability",
            payload: ""
        };
    if (text.startsWith("ok:"))
        return {
            accepted: true,
            code: "ok",
            payload: text.slice(3)
        };
    if (/^error:[a-z][a-z-]{0,63}$/.test(text))
        return {
            accepted: false,
            code: text.slice(6),
            payload: ""
        };
    return {
        accepted: false,
        code: "invalid-response",
        payload: ""
    };
}

function parseList(value, kind) {
    const parsed = parseResponse(value);
    if (!parsed.accepted || parsed.code !== "ok")
        return {
            accepted: false,
            code: parsed.code,
            items: []
        };
    if (parsed.payload.length === 0)
        return {
            accepted: true,
            code: "ok",
            items: []
        };
    const entries = parsed.payload.split(",");
    const limit = kind === "exclusions" ? 128 : 64;
    if (entries.length > limit)
        return {
            accepted: false,
            code: "list-too-large",
            items: []
        };
    const items = [];
    const seen = new Set();
    for (const entry of entries) {
        let item = entry;
        if (kind === "exclusions") {
            try {
                item = decodeURIComponent(entry);
            } catch (error) {
                return {
                    accepted: false,
                    code: "invalid-response",
                    items: []
                };
            }
        }
        const normalized = kind === "effects" ? instance(item) : kind === "catalog" ? effect(item) : exclusion(item);
        if (!normalized || seen.has(normalized))
            return {
                accepted: false,
                code: "invalid-response",
                items: []
            };
        seen.add(normalized);
        items.push(normalized);
    }
    return {
        accepted: true,
        code: "ok",
        items: items
    };
}

function containsExpected(kind, before, after, value, position) {
    if (kind === "add-effect")
        return after.length === before.length + 1 && after.includes(value) && before.every(item => after.includes(item));
    if (kind === "remove-effect")
        return after.length === before.length - 1 && !after.includes(value) && after.every(item => before.includes(item));
    if (kind === "move-effect") {
        if (after.length !== before.length || after[position] !== value)
            return false;
        return before.slice().sort().join(",") === after.slice().sort().join(",");
    }
    if (kind === "add-exclusion")
        return after.includes(value);
    if (kind === "remove-exclusion")
        return !after.includes(value);
    return false;
}

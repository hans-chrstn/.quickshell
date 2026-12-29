.pragma library

function mode(value) {
    const match = /^([1-9]\d{2,4})x([1-9]\d{2,4})@([1-9]\d{0,2}(?:\.\d{1,2})?)(?:Hz)?$/.exec(String(value || ""));
    return match ? {
        name: match[1] + "x" + match[2] + "@" + match[3],
        width: Number(match[1]),
        height: Number(match[2]),
        refresh: Number(match[3])
    } : null;
}

function availableModes(values) {
    const result = [];
    const seen = new Set();
    for (const value of Array.isArray(values) ? values : []) {
        const parsed = mode(value);
        if (!parsed || seen.has(parsed.name))
            continue;
        seen.add(parsed.name);
        result.push(parsed);
    }
    return result;
}

function currentMode(monitor, modes) {
    const width = Number(monitor?.width);
    const height = Number(monitor?.height);
    const refresh = Number(monitor?.refreshRate);
    const matched = modes.filter(item => item.width === width && item.height === height).sort((left, right) => Math.abs(left.refresh - refresh) - Math.abs(right.refresh - refresh));
    return matched[0]?.name || "";
}

function normalize(values) {
    const rows = [];
    for (const value of Array.isArray(values) ? values : []) {
        const name = String(value?.name || "");
        if (!/^[A-Za-z0-9._-]{1,64}$/.test(name) || value?.disabled === true)
            continue;
        const modes = availableModes(value.availableModes);
        const selectedMode = currentMode(value, modes);
        if (!selectedMode)
            continue;
        rows.push({
            name: name,
            label: String(value.model || value.description || name).slice(0, 96),
            x: Math.round(Number(value.x) || 0),
            y: Math.round(Number(value.y) || 0),
            mode: selectedMode,
            modes: modes,
            scale: Math.max(0.5, Math.min(3, Number(value.scale) || 1)),
            transform: Math.max(0, Math.min(3, Math.round(Number(value.transform) || 0))),
            vrr: value.vrr === true ? 1 : 0,
            colorManagement: /^[a-z0-9_]{1,32}$/.test(String(value.colorManagementPreset || "")) ? String(value.colorManagementPreset) : "srgb",
            bitdepth: String(value.currentFormat || "").includes("101010") || String(value.currentFormat || "").includes("XR30") ? 10 : 8
        });
    }
    return rows.sort((left, right) => left.x - right.x || left.y - right.y || left.name.localeCompare(right.name));
}

function geometry(record) {
    const selected = mode(record?.mode);
    if (!selected)
        return {
            width: 0,
            height: 0
        };
    const rotation = Number(record?.transform) || 0;
    const scale = Math.max(0.5, Number(record?.scale) || 1);
    return {
        width: (rotation % 2 ? selected.height : selected.width) / scale,
        height: (rotation % 2 ? selected.width : selected.height) / scale
    };
}

function layout(values) {
    const records = Array.isArray(values) ? values : [];
    if (records.length === 0)
        return {
            minX: 0,
            minY: 0,
            width: 1,
            height: 1
        };
    let minX = Infinity;
    let minY = Infinity;
    let maxX = -Infinity;
    let maxY = -Infinity;
    for (const record of records) {
        const size = geometry(record);
        minX = Math.min(minX, record.x);
        minY = Math.min(minY, record.y);
        maxX = Math.max(maxX, record.x + size.width);
        maxY = Math.max(maxY, record.y + size.height);
    }
    return {
        minX: minX,
        minY: minY,
        width: Math.max(1, maxX - minX),
        height: Math.max(1, maxY - minY)
    };
}

function luaRule(record) {
    const parsed = mode(record?.mode);
    const name = String(record?.name || "");
    const x = Math.round(Number(record?.x));
    const y = Math.round(Number(record?.y));
    const scale = Number(record?.scale);
    const transform = Number(record?.transform);
    const cm = String(record?.colorManagement || "srgb");
    const vrr = Number(record?.vrr);
    const bitdepth = Number(record?.bitdepth);
    if (!parsed || !/^[A-Za-z0-9._-]{1,64}$/.test(name) || !Number.isFinite(x) || !Number.isFinite(y) || Math.abs(x) > 20000 || Math.abs(y) > 20000 || !Number.isFinite(scale) || scale < 0.5 || scale > 3 || !Number.isInteger(transform) || transform < 0 || transform > 3 || !/^[a-z0-9_]{1,32}$/.test(cm) || ![0, 1].includes(vrr) || ![8, 10].includes(bitdepth))
        return "";
    return 'hl.monitor({ output = "' + name + '", mode = "' + parsed.name + '", position = "' + x + 'x' + y + '", scale = ' + scale + ', transform = ' + transform + ', vrr = ' + vrr + ', cm = "' + cm + '", bitdepth = ' + bitdepth + ' })';
}

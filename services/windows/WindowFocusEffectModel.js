.pragma library
.import "../../components/ColorWheelModel.js" as ColorModel

const builtins = [
    {
        id: "reveal",
        name: "Reveal",
        kind: "reveal",
        duration: 700,
        wash: 0.18,
        outline: 2,
        spread: 0.018
    },
    {
        id: "trace",
        name: "Trace",
        kind: "trace",
        duration: 820,
        wash: 0.04,
        outline: 3,
        spread: 0
    },
    {
        id: "pulse",
        name: "Pulse",
        kind: "pulse",
        duration: 620,
        wash: 0.22,
        outline: 3,
        spread: 0.024
    },
    {
        id: "outline",
        name: "Outline",
        kind: "outline",
        duration: 560,
        wash: 0,
        outline: 2,
        spread: 0
    },
    {
        id: "sweep",
        name: "Sweep",
        kind: "sweep",
        duration: 760,
        wash: 0.24,
        outline: 0,
        spread: 0
    },
    {
        id: "sway",
        name: "Sway",
        kind: "sway",
        duration: 900,
        wash: 0.16,
        outline: 0,
        spread: 0
    }
];

function boundedNumber(value, fallback, minimum, maximum) {
    const number = Number(value);
    return Number.isFinite(number) ? Math.max(minimum, Math.min(maximum, number)) : fallback;
}

function cleanName(value) {
    return String(value || "").replace(/[\x00-\x1f]/g, "").trim().slice(0, 36);
}

function normalizedColor(value) {
    return ColorModel.normalizeHex(value);
}

function normalizedCustom(value) {
    const id = String(value?.id || "");
    const name = cleanName(value?.name);
    if (!/^custom-[a-z0-9-]{1,48}$/.test(id) || !name)
        return null;
    const kind = ["reveal", "trace", "pulse", "outline", "sweep", "sway"].includes(value?.kind) ? value.kind : "reveal";
    return {
        id: id,
        name: name,
        kind: kind,
        duration: Math.round(boundedNumber(value.duration, 700, 350, 1400) / 10) * 10,
        wash: Math.round(boundedNumber(value.wash, 0.18, 0, 0.35) * 100) / 100,
        washColor: ColorModel.normalizeHex(value.washColor),
        outline: Math.round(boundedNumber(value.outline, 2, 1, 6)),
        outlineColor: ColorModel.normalizeHex(value.outlineColor),
        outlineOpacity: Math.round(boundedNumber(value.outlineOpacity, 1, 0, 1) * 100) / 100,
        spread: Math.round(boundedNumber(value.spread, 0.018, 0, 0.04) * 1000) / 1000
    };
}

function normalizedCustoms(values) {
    const result = [];
    const seen = new Set();
    for (const value of Array.isArray(values) ? values : []) {
        const preset = normalizedCustom(value);
        if (!preset || seen.has(preset.id))
            continue;
        seen.add(preset.id);
        result.push(preset);
        if (result.length >= 12)
            break;
    }
    return result;
}

function builtinPresets() {
    return builtins.map(item => Object.assign({}, item));
}

function find(id, customs) {
    if (id === "off")
        return null;
    return builtins.find(item => item.id === id) || normalizedCustoms(customs).find(item => item.id === id) || builtins[0];
}

function resolved(id, customs, color) {
    const preset = find(id, customs);
    if (!preset)
        return null;
    return Object.assign({}, preset, {
        outlineColor: preset.id?.startsWith("custom-") && preset.outlineColor ? preset.outlineColor : ColorModel.normalizeHex(color)
    });
}

function validId(id, customs) {
    return id === "off" || builtins.some(item => item.id === id) || normalizedCustoms(customs).some(item => item.id === id);
}

function create(name, base, customs) {
    const current = normalizedCustoms(customs);
    const cleaned = cleanName(name);
    if (!cleaned || current.length >= 12)
        return null;
    const source = find(base, current) || builtins[0];
    const slug = cleaned.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "").slice(0, 35) || "cue";
    let id = "custom-" + slug;
    for (let suffix = 2; current.some(item => item.id === id); ++suffix)
        id = "custom-" + slug + "-" + suffix;
    const preset = normalizedCustom(Object.assign({}, source, {
        id: id,
        name: cleaned
    }));
    return {
        preset: preset,
        presets: current.concat([preset])
    };
}

function update(id, changes, customs) {
    const current = normalizedCustoms(customs);
    const index = current.findIndex(item => item.id === id);
    if (index < 0)
        return null;
    const preset = normalizedCustom(Object.assign({}, current[index], changes || {}, {
        id: id
    }));
    if (!preset)
        return null;
    const presets = current.slice();
    presets[index] = preset;
    return {
        preset: preset,
        presets: presets
    };
}

function remove(id, customs) {
    const current = normalizedCustoms(customs);
    return current.some(item => item.id === id) ? current.filter(item => item.id !== id) : null;
}

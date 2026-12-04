.pragma library

const fields = {
    bass_enhancer: [numberField("amount", "Amount"), numberField("harmonics", "Harmonics"), numberField("scope", "Scope", "Hz")],
    bass_loudness: [numberField("loudness", "Loudness", "dB"), numberField("output", "Output", "dB"), numberField("link", "Link", "dB")],
    compressor: [numberField("threshold", "Threshold", "dB"), numberField("ratio", "Ratio"), numberField("attack", "Attack", "ms"), numberField("release", "Release", "ms")],
    crossfeed: [numberField("fcut", "Cutoff", "Hz", true), numberField("feed", "Feed", "dB")],
    deesser: [numberField("threshold", "Threshold", "dB"), numberField("ratio", "Ratio")],
    equalizer: [numberField("inputGain", "Input", "dB"), numberField("outputGain", "Output", "dB"), numberField("numBands", "Bands", "", true)],
    filter: [numberField("frequency", "Frequency", "Hz"), numberField("gain", "Gain", "dB"), numberField("quality", "Quality")],
    gate: [numberField("curveThreshold", "Threshold", "dB"), numberField("attack", "Attack", "ms"), numberField("release", "Release", "ms")],
    loudness: [numberField("volume", "Volume", "dB"), boolField("compensate", "Compensate")],
    rnnoise: [numberField("vadThres", "Voice threshold", "%"), numberField("wet", "Wet", "dB"), numberField("release", "Release", "ms")]
};

const effectIds = ["autogain", "autotune", "harmonizer", "bass_enhancer", "bass_loudness", "compressor", "convolver", "crossfeed", "crosstalk_canceller", "crusher", "crystalizer", "deepfilternet", "deesser", "delay", "echo_canceller", "equalizer", "midside_equalizer", "exciter", "expander", "filter", "gate", "level_meter", "limiter", "loudness", "maximizer", "multiband_compressor", "multiband_gate", "pitch", "reverb", "rnnoise", "speex", "stereo_tools", "voice_suppressor"];

const effectNames = {
    crosstalk_canceller: "Crosstalk Canceller",
    deepfilternet: "Deep Noise Remover",
    deesser: "Deesser",
    echo_canceller: "Echo Canceller",
    level_meter: "Level Meter",
    midside_equalizer: "Mid-Side Equalizer",
    reverb: "Reverberation",
    rnnoise: "Noise Reduction",
    speex: "Speech Processor",
    stereo_tools: "Stereo Tools",
    voice_suppressor: "Voice Suppressor"
};

function effectCatalog() {
    return effectIds.slice();
}

function searchEffects(catalog, query) {
    const needle = String(query || "").trim().toLowerCase();
    return (Array.isArray(catalog) ? catalog : []).filter(id => id.toLowerCase().includes(needle) || pluginName(id).toLowerCase().includes(needle)).sort((left, right) => pluginName(left).localeCompare(pluginName(right))).slice(0, 64);
}

function numberField(name, label, unit, integral) {
    return {
        name: name,
        label: label,
        unit: unit || "",
        type: integral ? "int" : "double"
    };
}

function boolField(name, label) {
    return {
        name: name,
        label: label,
        unit: "",
        type: "bool"
    };
}

function pluginName(pluginId) {
    if (effectNames[pluginId])
        return effectNames[pluginId];
    return String(pluginId || "").split("_").map(word => word.charAt(0).toUpperCase() + word.slice(1)).join(" ");
}

function parsePlugins(value, pipeline) {
    const seen = new Set();
    return String(value || "").split(",").map(value => value.trim()).filter(id => /^[a-z][a-z0-9_]*#[0-9]{1,3}$/.test(id) && !seen.has(id) && seen.add(id)).slice(0, 64).map((id, index) => {
        const separator = id.lastIndexOf("#");
        const pluginId = id.slice(0, separator);
        return {
            id: pipeline + ":" + id,
            instance: id,
            pluginId: pluginId,
            instanceId: Number(id.slice(separator + 1)),
            name: pluginName(pluginId),
            order: index
        };
    });
}

function fromConfig(value) {
    const result = {
        input: [],
        output: []
    };
    let section = "";
    for (const rawLine of String(value || "").split(/\r?\n/)) {
        const line = rawLine.trim();
        if (line.startsWith("[") && line.endsWith("]")) {
            section = line.slice(1, -1);
            continue;
        }
        if (!line.startsWith("plugins="))
            continue;
        if (section === "StreamInputs")
            result.input = parsePlugins(line.slice(8), "input");
        else if (section === "StreamOutputs")
            result.output = parsePlugins(line.slice(8), "output");
    }
    return result;
}

function exclusionsFromConfig(value) {
    const result = {
        input: [],
        output: []
    };
    let section = "";
    for (const rawLine of String(value || "").split(/\r?\n/)) {
        const line = rawLine.trim();
        if (line.startsWith("[") && line.endsWith("]")) {
            section = line.slice(1, -1);
            continue;
        }
        if (!line.startsWith("blocklist="))
            continue;
        const target = section === "StreamInputs" ? "input" : section === "StreamOutputs" ? "output" : "";
        if (!target)
            continue;
        const seen = new Set();
        result[target] = line.slice(10).split(",").map(name => name.trim()).filter(name => name.length > 0 && name.length <= 128 && !seen.has(name) && seen.add(name)).slice(0, 128);
    }
    return result;
}

function propertyFields(pluginId) {
    const specialized = fields[pluginId] || [];
    const base = [boolField("bypass", "Bypass")];
    if (pluginId !== "equalizer")
        base.push(numberField("inputGain", "Input", "dB"), numberField("outputGain", "Output", "dB"));
    return base.concat(specialized);
}

function propertyField(pluginId, name) {
    return propertyFields(pluginId).find(field => field.name === name) || null;
}

function parseProperty(value, type) {
    const text = String(value === undefined || value === null ? "" : value).trim();
    if (type === "bool") {
        if (text === "true" || text === "1")
            return {
                valid: true,
                value: true
            };
        if (text === "false" || text === "0")
            return {
                valid: true,
                value: false
            };
        return {
            valid: false,
            value: false
        };
    }
    if (!/^[+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?$/.test(text))
        return {
            valid: false,
            value: 0
        };
    const number = Number(text);
    return {
        valid: Number.isFinite(number) && Math.abs(number) <= 100000 && (type !== "int" || Number.isInteger(number)),
        value: number
    };
}

function sameProperty(left, right, type) {
    return type === "bool" ? left === right : Math.abs(Number(left) - Number(right)) < 0.000001;
}

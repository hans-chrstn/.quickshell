.pragma library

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

function parsePropertyCatalog(contents) {
    const catalog = ({});
    const rows = String(contents || "").split(/\r?\n/);
    for (const row of rows) {
        const match = row.match(/^\| \*\*([a-z][a-z0-9_]*)\*\* \| `([A-Za-z][A-Za-z0-9]*)` \| (Bool|Double|Int|Enum|String) \| (.*?) \|$/);
        if (!match)
            continue;
        const id = match[1];
        const name = match[2];
        const kind = match[3];
        const choices = [];
        if (kind === "Enum") {
            const choicePattern = /(?:^|, )(\d+): `([^`]+)`/g;
            const choicesText = (match[4].match(/\(Choices: (.*)\)<\/small>/) || [])[1] || "";
            let choice;
            while ((choice = choicePattern.exec(choicesText)) !== null)
                choices.push({
                    value: Number(choice[1]),
                    label: choice[2]
                });
        }
        const label = name.replace(/([a-z0-9])([A-Z])/g, "$1 $2").replace(/([a-z])([0-9]+)/g, "$1 $2").replace(/^./, letter => letter.toUpperCase()).replace(/\bHpf\b/g, "HPF").replace(/\bLpf\b/g, "LPF").replace(/\bVad\b/g, "VAD").replace(/\bFft\b/g, "FFT").replace(/\bSc\b/g, "Sidechain");
        if (!catalog[id])
            catalog[id] = [];
        catalog[id].push({
            name: name,
            label: label,
            unit: "",
            type: kind === "Bool" ? "bool" : kind === "Double" ? "double" : kind === "String" ? "string" : kind === "Enum" ? "enum" : "int",
            choices: choices
        });
    }
    return catalog;
}

function equalizerGlobalFields(pluginId) {
    if (pluginId !== "equalizer" && pluginId !== "midside_equalizer")
        return [];
    const pitchNames = pluginId === "midside_equalizer" ? ["pitchMid", "pitchSide"] : ["pitchLeft", "pitchRight"];
    const numeric = (name, label, unit, minimum, maximum, step) => ({
                name: name,
                label: label,
                unit: unit,
                type: Number.isInteger(step) ? "int" : "double",
                choices: [],
                slider: {
                    minimum: minimum,
                    maximum: maximum,
                    step: step
                }
            });
    const enumeration = (name, label, labels) => ({
                name: name,
                label: label,
                unit: "",
                type: "enum",
                choices: labels.map((choice, value) => ({
                            value: value,
                            label: choice
                        }))
            });
    return [numeric("inputGain", "Input", "dB", -36, 36, 0.1), numeric("outputGain", "Output", "dB", -36, 36, 0.1), enumeration("mode", "Mode", ["IIR", "FIR", "FFT", "SPM", "MP FIR", "MP FFT", "MP SPM"]), enumeration("decramp", "Decramping", ["Off", "x2", "x3", "x4", "x6", "x8"]), numeric("numBands", "Bands", "", 1, 32, 1), numeric("balance", "Balance", "%", -100, 100, 1), numeric(pitchNames[0], pluginId === "midside_equalizer" ? "Pitch mid" : "Pitch left", "st", -120, 120, 0.01), numeric(pitchNames[1], pluginId === "midside_equalizer" ? "Pitch side" : "Pitch right", "st", -120, 120, 0.01)];
}

function equalizerBandFields(band, channel) {
    if (!Number.isInteger(band) || band < 0 || band > 31 || !["left", "right", "mid", "side"].includes(channel))
        return [];
    const prefix = channel + ":band" + band;
    const choices = labels => labels.map((label, value) => ({
                    value: value,
                    label: label
                }));
    return [
        {
            name: prefix + "Frequency",
            label: "Frequency",
            unit: "Hz",
            type: "double",
            choices: [],
            slider: {
                minimum: 10,
                maximum: 24000,
                step: 0.001,
                logarithmic: true
            }
        },
        {
            name: prefix + "Gain",
            label: "Gain",
            unit: "dB",
            type: "double",
            choices: []
        },
        {
            name: prefix + "Q",
            label: "Q",
            unit: "",
            type: "double",
            choices: []
        },
        {
            name: prefix + "Type",
            label: "Type",
            unit: "",
            type: "enum",
            choices: choices(["Off", "Bell", "Hi-pass", "Hi-shelf", "Lo-pass", "Lo-shelf", "Notch", "Resonance", "Allpass", "Bandpass", "Ladder-pass", "Ladder-rej"])
        },
        {
            name: prefix + "Mode",
            label: "Mode",
            unit: "",
            type: "enum",
            choices: choices(["RLC (BT)", "RLC (MT)", "BWC (BT)", "BWC (MT)", "LRX (BT)", "LRX (MT)", "APO (DR)"])
        },
        {
            name: prefix + "Slope",
            label: "Slope",
            unit: "",
            type: "enum",
            choices: choices(["x1", "x2", "x3", "x4"])
        },
        {
            name: prefix + "Solo",
            label: "Solo",
            unit: "",
            type: "bool",
            choices: []
        },
        {
            name: prefix + "Mute",
            label: "Mute",
            unit: "",
            type: "bool",
            choices: []
        },
        {
            name: prefix + "Width",
            label: "Width",
            unit: "",
            type: "double",
            choices: []
        }
    ];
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

function propertyFields(pluginId, catalog, band, channel) {
    if (catalog && Array.isArray(catalog[pluginId])) {
        const globals = equalizerGlobalFields(pluginId);
        const available = catalog[pluginId].map(field => Object.assign({}, field, globals.find(global => global.name === field.name) || ({})));
        if ((pluginId === "equalizer" || pluginId === "midside_equalizer") && Number.isInteger(band))
            return equalizerBandFields(band, channel || (pluginId === "equalizer" ? "left" : "mid")).concat(available);
        return available;
    }
    return [];
}

function propertyField(pluginId, name, catalog, band, channel) {
    return propertyFields(pluginId, catalog, band, channel).find(field => field.name === name) || null;
}

function parseProperty(value, type) {
    const text = String(value === undefined || value === null ? "" : value).trim();
    if (type === "string")
        return {
            valid: text.length <= 512 && !/[:\r\n\x00-\x1f\x7f]/.test(text),
            value: text
        };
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
        valid: Number.isFinite(number) && Math.abs(number) <= 100000 && (type !== "int" && type !== "enum" || Number.isInteger(number)),
        value: number
    };
}

function sameProperty(left, right, type) {
    return type === "bool" || type === "string" ? left === right : Math.abs(Number(left) - Number(right)) < 0.000001;
}

.pragma library

const quickToggles = {
    autogain: [
        {
            property: "forceSilence",
            label: "Force silence"
        }
    ],
    autotune: [
        {
            property: "fastMode",
            label: "Fast correction"
        }
    ],
    bass_enhancer: [
        {
            property: "listen",
            label: "Listen to bass"
        }
    ],
    compressor: [
        {
            property: "sidechainListen",
            label: "Listen to sidechain"
        },
        {
            property: "stereoSplit",
            label: "Stereo split"
        }
    ],
    convolver: [
        {
            property: "autogain",
            label: "Autogain"
        }
    ],
    crystalizer: [
        {
            property: "oversampling",
            label: "Oversampling"
        },
        {
            property: "adaptiveIntensity",
            label: "Adaptive intensity"
        },
        {
            property: "useFixedQuantum",
            label: "Fixed quantum"
        }
    ],
    deesser: [
        {
            property: "scListen",
            label: "Listen to sidechain"
        }
    ],
    delay: [
        {
            property: "invertPhaseL",
            label: "Invert left phase"
        },
        {
            property: "invertPhaseR",
            label: "Invert right phase"
        }
    ],
    exciter: [
        {
            property: "listen",
            label: "Listen to exciter"
        }
    ],
    expander: [
        {
            property: "sidechainListen",
            label: "Listen to sidechain"
        },
        {
            property: "stereoSplit",
            label: "Stereo split"
        }
    ],
    gate: [
        {
            property: "sidechainListen",
            label: "Listen to sidechain"
        },
        {
            property: "stereoSplit",
            label: "Stereo split"
        }
    ],
    limiter: [
        {
            property: "gainBoost",
            label: "Threshold boost"
        },
        {
            property: "alr",
            label: "Automatic level"
        }
    ],
    loudness: [
        {
            property: "clipping",
            label: "Enable clipping"
        }
    ],
    multiband_compressor: [
        {
            property: "stereoSplit",
            label: "Stereo split"
        }
    ],
    multiband_gate: [
        {
            property: "stereoSplit",
            label: "Stereo split"
        }
    ],
    pitch: [
        {
            property: "quickSeek",
            label: "Quick seek"
        },
        {
            property: "antiAlias",
            label: "Anti-aliasing"
        }
    ],
    rnnoise: [
        {
            property: "useStandardModel",
            label: "Standard model"
        }
    ],
    voice_suppressor: [
        {
            property: "invertedMode",
            label: "Inverted mode"
        }
    ]
};

const equalizerActions = [
    {
        id: "flat",
        label: "Flat response"
    },
    {
        id: "frequencies",
        label: "Calculate frequencies"
    },
    {
        id: "sort",
        label: "Sort bands"
    },
    {
        id: "import-apo",
        label: "Import APO"
    },
    {
        id: "import-graphic",
        label: "Import GraphicEQ"
    },
    {
        id: "export-apo",
        label: "Export APO"
    }
];

function quickFields(pluginId) {
    return (quickToggles[String(pluginId || "")] || []).map(entry => entry.property);
}

function actions(pluginId) {
    const id = String(pluginId || "");
    const toggles = (quickToggles[id] || []).map(entry => ({
                id: "toggle:" + entry.property,
                label: entry.label,
                property: entry.property
            }));
    const special = id === "equalizer" || id === "midside_equalizer" ? equalizerActions : ["autogain", "level_meter", "pitch", "deepfilternet"].includes(id) ? [
        {
            id: "reset-history",
            label: "Clear history"
        }
    ] : id === "convolver" ? [
        {
            id: "import-impulse",
            label: "Import impulse"
        }
    ] : id === "rnnoise" ? [
        {
            id: "import-model",
            label: "Import model"
        }
    ] : [];
    return toggles.concat(special, [
        {
            id: "reset",
            label: "Reset effect",
            separatorBefore: toggles.length > 0 || special.length > 0
        }
    ]);
}

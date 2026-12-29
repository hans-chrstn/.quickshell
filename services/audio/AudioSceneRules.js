.pragma library

function normalized(values, scenes) {
    const knownScenes = new Set((Array.isArray(scenes) ? scenes : []).map(scene => String(scene?.id || "")));
    const rows = [];
    const seen = new Set();
    for (const value of Array.isArray(values) ? values : []) {
        if (rows.length >= 32)
            break;
        const sceneId = String(value?.sceneId || "").trim().slice(0, 96);
        const deviceKey = String(value?.deviceKey || "").trim().toLowerCase().slice(0, 256);
        if (!knownScenes.has(sceneId) || !/^(output|input)-device:[^\u0000-\u001f\u007f]+$/.test(deviceKey) || seen.has(deviceKey))
            continue;
        seen.add(deviceKey);
        rows.push({
            sceneId: sceneId,
            deviceKey: deviceKey
        });
    }
    return rows;
}

function newlyAvailable(previousKeys, records) {
    const before = new Set(Array.isArray(previousKeys) ? previousKeys : []);
    const current = new Set();
    for (const record of Array.isArray(records) ? records : []) {
        const key = String(record?.stableKey || "").toLowerCase();
        if (record?.ready === true && /^(output|input)-device:/.test(key))
            current.add(key);
    }
    return {
        current: Array.from(current).sort(),
        added: Array.from(current).filter(key => !before.has(key)).sort()
    };
}

function matchingRule(rules, addedKeys) {
    const added = new Set(Array.isArray(addedKeys) ? addedKeys : []);
    return (Array.isArray(rules) ? rules : []).find(rule => added.has(rule.deviceKey)) || null;
}

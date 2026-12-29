.pragma library

const maximumRules = 16;
const maximumConditions = 4;

function cleanText(value, length) {
    return String(value || "").replace(/[\u0000-\u001f\u007f]/g, " ").trim().slice(0, length);
}

function normalizedCondition(value) {
    const kind = String(value?.kind || "");
    const operand = cleanText(value?.value, kind === "device" ? 256 : 120);
    if (kind === "app" && /^[A-Za-z0-9._-]{1,120}$/.test(operand))
        return {
            kind: kind,
            value: operand.toLowerCase(),
            not: value?.not === true
        };
    if (kind === "title" && operand.length >= 2)
        return {
            kind: kind,
            value: operand,
            not: value?.not === true
        };
    if (kind === "device" && /^(output|input)-device:[^\u0000-\u001f\u007f]+$/.test(operand))
        return {
            kind: kind,
            value: operand.toLowerCase(),
            not: value?.not === true
        };
    return null;
}

function normalizedRule(value, scenes) {
    const id = cleanText(value?.id, 64);
    const name = cleanText(value?.name, 48);
    const sceneId = cleanText(value?.sceneId, 96);
    const knownScenes = new Set((Array.isArray(scenes) ? scenes : []).map(scene => scene.id));
    const source = Array.isArray(value?.conditions) ? value.conditions : [];
    const conditions = source.map(normalizedCondition);
    if (!/^audio-rule-[a-z0-9-]{1,52}$/.test(id) || !name || !knownScenes.has(sceneId) || conditions.length === 0 || conditions.length > maximumConditions || conditions.some(condition => condition === null))
        return null;
    return {
        id: id,
        name: name,
        enabled: value?.enabled === true,
        logic: value?.logic === "any" ? "any" : "all",
        conditions: conditions,
        action: value?.action === "apply" ? "apply" : "suggest",
        sceneId: sceneId
    };
}

function normalizedRules(values, scenes) {
    const rules = [];
    const seen = new Set();
    for (const value of Array.isArray(values) ? values : []) {
        const rule = normalizedRule(value, scenes);
        if (!rule || seen.has(rule.id))
            continue;
        seen.add(rule.id);
        rules.push(rule);
        if (rules.length >= maximumRules)
            break;
    }
    return rules;
}

function matchWindow(condition, window) {
    if (condition.kind === "app")
        return String(window?.appId || "").toLowerCase() === condition.value;
    if (condition.kind === "title")
        return String(window?.title || "").toLowerCase().includes(condition.value.toLowerCase());
    return false;
}

function matches(rule, windows, devices) {
    if (!rule?.conditions?.length)
        return false;
    const availableDevices = new Set((Array.isArray(devices) ? devices : []).filter(device => device?.ready === true).map(device => String(device.stableKey || "").toLowerCase()));
    const windowConditions = rule.conditions.filter(condition => condition.kind !== "device");
    const deviceConditions = rule.conditions.filter(condition => condition.kind === "device");
    const currentWindows = Array.isArray(windows) ? windows : [];
    const deviceMatches = condition => availableDevices.has(condition.value) !== (condition.not === true);
    const windowMatches = condition => currentWindows.some(window => matchWindow(condition, window)) !== (condition.not === true);
    if (rule.logic === "any")
        return deviceConditions.some(deviceMatches) || windowConditions.some(windowMatches);
    const requiredWindows = windowConditions.filter(condition => !condition.not);
    const excludedWindows = windowConditions.filter(condition => condition.not);
    return deviceConditions.every(deviceMatches) && (requiredWindows.length === 0 || currentWindows.some(window => requiredWindows.every(condition => matchWindow(condition, window)))) && excludedWindows.every(condition => !currentWindows.some(window => matchWindow(condition, window)));
}

function requiresWindows(rules) {
    return (rules || []).some(rule => rule.enabled && rule.conditions.some(condition => condition.kind !== "device"));
}

function requiresDevices(rules) {
    return (rules || []).some(rule => rule.enabled && rule.conditions.some(condition => condition.kind === "device"));
}

function firstRisingRule(rules, previous, current, lastFireMs, now) {
    return (rules || []).find(rule => rule.enabled && current?.[rule.id] === true && previous?.[rule.id] !== true && now - Number(lastFireMs?.[rule.id] || 0) >= 120000) || null;
}

.pragma library

function label(value, limit = 120) {
    return String(value || "").replace(/[\x00-\x1f]/g, "").trim().slice(0, limit);
}

function modifiers(mask) {
    const value = Number(mask) || 0;
    const names = [];
    for (const [bit, name] of [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"], [2, "Caps"], [16, "Mod2"], [32, "Mod3"], [128, "Mod5"]]) {
        if (value & bit)
            names.push(name);
    }
    return names;
}

function actionName(row) {
    const described = label(row?.description);
    if (described)
        return described;
    const dispatcher = label(row?.dispatcher);
    const match = dispatcher.match(/^HL\.Dispatcher\(([^)]+)\)$/);
    if (match) {
        const name = match[1].replace(/_/g, " ");
        return name.slice(0, 1).toUpperCase() + name.slice(1);
    }
    return "Custom action";
}

function normalizeBinds(values) {
    const items = [];
    const seen = new Set();
    for (const row of Array.isArray(values) ? values : []) {
        const key = label(row?.key, 80);
        const modmask = Number(row?.modmask) || 0;
        if (!key || !Number.isInteger(modmask) || modmask < 0)
            continue;
        const submap = label(row?.submap, 80);
        const sequence = modifiers(modmask).concat([key]).join(" + ");
        const trigger = [submap, modmask, key.toLowerCase(), row?.release === true ? "release" : "press"].join("|");
        const id = "bind:" + items.length;
        if (seen.has(id))
            continue;
        seen.add(id);
        items.push({
            id: id,
            kind: "bind",
            title: actionName(row),
            sequence: sequence,
            submap: submap,
            trigger: trigger,
            conflict: false,
            detail: label(row?.dispatcher, 120)
        });
        if (items.length >= 256)
            break;
    }
    const counts = new Map();
    for (const item of items)
        counts.set(item.trigger, (counts.get(item.trigger) || 0) + 1);
    return items.map(item => Object.assign({}, item, {
            conflict: counts.get(item.trigger) > 1
        }));
}

function normalizeGlobals(values) {
    const items = [];
    const seen = new Set();
    for (const row of Array.isArray(values) ? values : []) {
        const name = label(row?.name, 120);
        if (!name || seen.has(name))
            continue;
        seen.add(name);
        items.push({
            id: "global:" + name,
            kind: "global",
            title: label(row?.description, 160) || name,
            sequence: "",
            submap: "",
            trigger: "",
            conflict: false,
            detail: name
        });
        if (items.length >= 128)
            break;
    }
    return items;
}

function search(items, query, score, limit = 12) {
    const text = label(query, 100);
    if (!text)
        return [];
    const matches = [];
    for (const item of items || []) {
        const rank = Math.max(score(text, item.title), score(text, item.sequence) * 0.8, score(text, item.submap) * 0.5);
        if (rank > 0)
            matches.push(Object.assign({}, item, {
                score: rank
            }));
    }
    matches.sort((a, b) => b.score - a.score || a.title.localeCompare(b.title));
    return matches.slice(0, Math.max(0, limit));
}

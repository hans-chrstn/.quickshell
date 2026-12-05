.pragma library

function rows(nodes, pipeline, exclusions) {
    const role = pipeline === "input" ? "recording-stream" : "playback-stream";
    const blocked = new Set(Array.isArray(exclusions) ? exclusions : []);
    const available = new Map();
    for (const node of nodes || []) {
        if (node?.role !== role)
            continue;
        const name = String(node.name || "").trim();
        if (name.length === 0 || name.length > 128 || /[\x00-\x1f\x7f]/.test(name))
            continue;
        if (!available.has(name))
            available.set(name, {
                name: name,
                label: String(node.applicationName || node.displayName || name).replace(/\s+/g, " ").trim().slice(0, 160) || name,
                icon: String(node.iconName || ""),
                active: true,
                excluded: blocked.has(name)
            });
    }
    for (const name of blocked) {
        if (!available.has(name))
            available.set(name, {
                name: name,
                label: name,
                icon: "",
                active: false,
                excluded: true
            });
    }
    return Array.from(available.values()).sort((left, right) => Number(right.active) - Number(left.active) || Number(right.excluded) - Number(left.excluded) || left.label.localeCompare(right.label) || left.name.localeCompare(right.name));
}

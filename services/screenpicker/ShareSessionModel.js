.pragma library

function newPaths(baseline, active) {
    const previous = new Set(Array.isArray(baseline) ? baseline : []);
    return (Array.isArray(active) ? active : []).filter(key => typeof key === "string" && !previous.has(key)).slice(0, 16);
}

function tracksActivePath(tracked, active) {
    const current = new Set(Array.isArray(active) ? active : []);
    return (Array.isArray(tracked) ? tracked : []).some(key => current.has(key));
}

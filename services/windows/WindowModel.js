.pragma library

function normalize(toplevels) {
    const windows = [];
    const seen = new Set();
    for (const toplevel of toplevels || []) {
        const data = toplevel?.lastIpcObject || ({});
        const address = canonicalAddress(toplevel?.address || data.address);
        const workspace = toplevel?.workspace;
        const monitor = toplevel?.monitor;
        if (!address || seen.has(address) || data.mapped === false || data.hidden === true || !monitor?.name || !workspace)
            continue;
        seen.add(address);
        const title = String(toplevel.title || data.title || data.class || "Window").slice(0, 180);
        const appId = String(data.class || data.initialClass || "").slice(0, 120);
        windows.push({
            id: "window:" + address,
            address: address,
            title: title,
            appId: appId,
            pid: Number.isSafeInteger(Number(data.pid)) && Number(data.pid) > 0 ? Number(data.pid) : 0,
            screenName: String(monitor?.name || ""),
            workspaceId: Number(workspace?.id || data.workspace?.id || 0),
            workspaceName: String(workspace?.name || data.workspace?.name || ""),
            geometry: data.at && data.size ? {
                x: Number(data.at[0]),
                y: Number(data.at[1]),
                width: Number(data.size[0]),
                height: Number(data.size[1])
            } : null,
            pinned: data.pinned === true
        });
    }
    return windows;
}

function canonicalAddress(value) {
    const raw = String(value || "");
    const digits = raw.startsWith("0x") ? raw.slice(2) : raw;
    return /^[0-9a-f]+$/i.test(digits) && /[1-9a-f]/i.test(digits) ? "0x" + digits.toLowerCase() : "";
}

function focusCommand(address, usingLua) {
    const canonical = canonicalAddress(address);
    if (!canonical)
        return "";
    const selector = "address:" + canonical;
    return usingLua ? 'hl.dsp.focus({ window = "' + selector + '" })' : "focuswindow " + selector;
}

function search(windows, query, scorer, limit) {
    const text = String(query || "").trim();
    if (!text)
        return [];
    const matches = [];
    for (const window of windows || []) {
        const titleScore = scorer(text, window.title);
        const appScore = scorer(text, window.appId) * 0.75;
        const score = Math.max(titleScore, appScore);
        if (score > 0)
            matches.push(Object.assign({}, window, {
                score: Math.min(1080, score + 80)
            }));
    }
    matches.sort((a, b) => b.score - a.score || a.title.localeCompare(b.title) || a.address.localeCompare(b.address));
    return matches.slice(0, Math.max(0, limit));
}

function cueRectangle(window, screen) {
    const geometry = window?.geometry;
    if (!geometry || !screen || window.screenName !== screen.name)
        return null;
    const x = Math.max(0, geometry.x - screen.x);
    const y = Math.max(0, geometry.y - screen.y);
    const right = Math.min(screen.width, geometry.x + geometry.width - screen.x);
    const bottom = Math.min(screen.height, geometry.y + geometry.height - screen.y);
    return Number.isFinite(x + y + right + bottom) && right > x && bottom > y ? {
        x: x,
        y: y,
        width: right - x,
        height: bottom - y
    } : null;
}

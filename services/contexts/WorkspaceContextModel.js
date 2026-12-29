.pragma library

function text(value, limit) {
    return String(value || "").replace(/[\x00-\x1f]/g, "").trim().slice(0, limit);
}

function normalizedPlacement(value) {
    const appId = text(value?.appId, 120);
    const title = text(value?.title, 180);
    const screenName = text(value?.screenName, 80);
    const workspaceId = Math.round(Number(value?.workspaceId));
    if (!appId || !screenName || !Number.isFinite(workspaceId) || workspaceId < 1 || workspaceId > 100)
        return null;
    const preview = value?.preview || ({});
    const bounded = key => Math.max(0, Math.min(1, Number(preview[key]) || 0));
    return {
        appId: appId,
        title: title,
        screenName: screenName,
        workspaceId: workspaceId,
        preview: {
            x: bounded("x"),
            y: bounded("y"),
            width: bounded("width"),
            height: bounded("height")
        }
    };
}

function normalizedContext(value) {
    const id = text(value?.id, 60);
    const name = text(value?.name, 48);
    if (!/^context-[a-z0-9-]+$/.test(id) || !name)
        return null;
    const placements = [];
    for (const valuePlacement of Array.isArray(value?.placements) ? value.placements : []) {
        const placement = normalizedPlacement(valuePlacement);
        if (placement)
            placements.push(placement);
        if (placements.length >= 32)
            break;
    }
    const wallpapers = ({});
    for (const [screenName, path] of Object.entries(value?.wallpapers || ({})).slice(0, 8)) {
        const name = text(screenName, 80);
        const wallpaper = text(path, 2048);
        if (name && wallpaper.startsWith("/"))
            wallpapers[name] = wallpaper;
    }
    return {
        id: id,
        name: name,
        placements: placements,
        audioSceneId: text(value?.audioSceneId, 80),
        doNotDisturb: value?.doNotDisturb === null || value?.doNotDisturb === undefined ? null : Boolean(value.doNotDisturb),
        wallpapers: wallpapers
    };
}

function normalizedContexts(values) {
    const result = [];
    const ids = new Set();
    for (const value of Array.isArray(values) ? values : []) {
        const context = normalizedContext(value);
        if (!context || ids.has(context.id))
            continue;
        ids.add(context.id);
        result.push(context);
        if (result.length >= 12)
            break;
    }
    return result;
}

function create(name, placements, wallpapers, doNotDisturb, contexts) {
    const current = normalizedContexts(contexts);
    const cleaned = text(name, 48);
    if (!cleaned || current.length >= 12)
        return null;
    const slug = cleaned.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "").slice(0, 40) || "workspace";
    let id = "context-" + slug;
    for (let suffix = 2; current.some(item => item.id === id); ++suffix)
        id = "context-" + slug + "-" + suffix;
    const context = normalizedContext({
        id: id,
        name: cleaned,
        placements: placements,
        wallpapers: wallpapers,
        doNotDisturb: doNotDisturb
    });
    return {
        context: context,
        contexts: current.concat([context])
    };
}

function update(id, changes, contexts) {
    const current = normalizedContexts(contexts);
    const index = current.findIndex(item => item.id === id);
    if (index < 0)
        return null;
    const next = normalizedContext(Object.assign({}, current[index], changes || {}, {
        id: id
    }));
    if (!next)
        return null;
    const updated = current.slice();
    updated[index] = next;
    return {
        context: next,
        contexts: updated
    };
}

function plan(context, windows, screens, audioSceneIds) {
    const saved = normalizedContext(context);
    if (!saved)
        return null;
    const liveWindows = Array.isArray(windows) ? windows : [];
    const availableScreens = new Set(screens || []);
    const changes = [];
    const missing = [];
    const matched = new Set();
    for (const placement of saved.placements) {
        if (!availableScreens.has(placement.screenName)) {
            missing.push(placement.appId + " · " + placement.screenName);
            continue;
        }
        let candidates = liveWindows.filter(window => window.appId === placement.appId && window.title === placement.title && !matched.has(window.address));
        if (candidates.length === 0)
            candidates = liveWindows.filter(window => window.appId === placement.appId && !matched.has(window.address));
        if (candidates.length !== 1) {
            missing.push(placement.title || placement.appId);
            continue;
        }
        const window = candidates[0];
        matched.add(window.address);
        if (window.screenName !== placement.screenName) {
            missing.push((placement.title || placement.appId) + " · " + placement.screenName);
            continue;
        }
        if (window.workspaceId !== placement.workspaceId)
            changes.push({
                address: window.address,
                workspaceId: placement.workspaceId,
                appId: placement.appId
            });
    }
    if (saved.audioSceneId && !(audioSceneIds || []).includes(saved.audioSceneId))
        missing.push("Audio scene");
    for (const screenName of Object.keys(saved.wallpapers)) {
        if (!availableScreens.has(screenName))
            missing.push("Wallpaper · " + screenName);
    }
    return {
        context: saved,
        changes: changes,
        missing: missing,
        audioSceneAvailable: !saved.audioSceneId || (audioSceneIds || []).includes(saved.audioSceneId)
    };
}

function moveCommand(address, workspaceId, usingLua) {
    const canonical = /^0x[0-9a-f]+$/i.test(String(address || "")) ? String(address).toLowerCase() : "";
    const workspace = Math.round(Number(workspaceId));
    if (!canonical || !Number.isFinite(workspace) || workspace < 1 || workspace > 100)
        return "";
    return usingLua ? 'hl.dsp.window.move({ workspace = "' + workspace + '", follow = false, window = "address:' + canonical + '" })' : "movetoworkspacesilent " + workspace + ",address:" + canonical;
}

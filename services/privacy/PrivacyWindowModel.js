.pragma library

function matchingWindow(application, windows) {
    const identity = String(application || "").trim().toLowerCase();
    if (!identity)
        return null;
    const candidates = (windows || []).filter(window => String(window.appId || "").trim().toLowerCase() === identity && window.geometry && window.screenName);
    return candidates.length === 1 ? candidates[0] : null;
}

function attributed(microphoneState, videoState, windows) {
    const markers = [];
    const seen = new Set();
    const clients = new Map((microphoneState?.clients || []).map(client => [client.key, client]));
    for (const path of microphoneState?.paths || []) {
        if (!path.microphone)
            continue;
        const window = matchingWindow(clients.get(path.clientKey)?.applicationKey, windows);
        if (!window || seen.has("microphone:" + window.address))
            continue;
        seen.add("microphone:" + window.address);
        markers.push({
            address: window.address,
            screenName: window.screenName,
            workspaceId: window.workspaceId,
            pinned: window.pinned,
            geometry: window.geometry,
            kind: "microphone"
        });
    }
    for (const path of videoState?.paths || []) {
        if (path.kind !== "camera")
            continue;
        const window = matchingWindow(path.application, windows);
        if (!window || seen.has("camera:" + window.address))
            continue;
        seen.add("camera:" + window.address);
        markers.push({
            address: window.address,
            screenName: window.screenName,
            workspaceId: window.workspaceId,
            pinned: window.pinned,
            geometry: window.geometry,
            kind: "camera"
        });
    }
    return markers.slice(0, 12);
}

function visibleOnScreen(markers, screenName, workspaceId, windows) {
    const current = new Map((windows || []).map(window => [window.address, window]));
    return (markers || []).filter(marker => {
        const window = current.get(marker.address);
        return marker.screenName === screenName && (marker.pinned || marker.workspaceId === workspaceId) && window?.screenName === screenName && window.workspaceId === marker.workspaceId && Boolean(window.geometry);
    });
}

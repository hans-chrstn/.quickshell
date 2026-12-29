.pragma library
.import "../launcher/StableIdentityList.js" as StableIdentityList

function runningApps(windows, limit = 24) {
    const choices = [];
    const seen = new Set();
    for (const window of Array.isArray(windows) ? windows : []) {
        const id = String(window?.appId || "").trim();
        const key = id.toLowerCase();
        if (!key || seen.has(key))
            continue;
        seen.add(key);
        const title = String(window?.title || "").trim();
        choices.push({
            id: id,
            name: id,
            icon: id,
            subtitle: title === id ? "" : title
        });
        if (choices.length >= Math.max(1, Math.min(32, Number(limit) || 24)))
            break;
    }
    return StableIdentityList.stabilize("window.appChoices." + Math.max(1, Math.min(32, Number(limit) || 24)), "running", choices);
}

.pragma library
.import "../launcher/StableIdentityList.js" as StableIdentityList

function runningApps(windows, limit = 24, includeUnidentified = false) {
    const choices = [];
    const seen = new Set();
    for (const window of Array.isArray(windows) ? windows : []) {
        const id = String(window?.appId || "").trim();
        const pid = Number(window?.pid);
        const fallbackId = !id && includeUnidentified && Number.isSafeInteger(pid) && pid > 0 ? "pid:" + pid : "";
        const key = (id || fallbackId).toLowerCase();
        if (!key || seen.has(key))
            continue;
        seen.add(key);
        const title = String(window?.title || "").trim();
        choices.push({
            id: id || fallbackId,
            name: id || title || "Process " + pid,
            icon: id,
            subtitle: id ? title === id ? "" : title : "PID " + pid
        });
        if (choices.length >= Math.max(1, Math.min(32, Number(limit) || 24)))
            break;
    }
    return StableIdentityList.stabilize("window.appChoices." + Math.max(1, Math.min(32, Number(limit) || 24)) + "." + includeUnidentified, "running", choices);
}

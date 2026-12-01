.pragma library

var maximumProcesses = 4096;
var maximumVisible = 80;

function seconds(value) {
    const parts = String(value || "").split("-");
    if (parts.length > 2)
        return NaN;
    const units = parts[parts.length - 1].split(":").map(Number);
    if (units.length < 2 || units.length > 3 || units.some(unit => !Number.isFinite(unit) || unit < 0))
        return NaN;
    let total = 0;
    for (const unit of units)
        total = total * 60 + unit;
    return total + (parts.length === 2 ? Number(parts[0]) * 86400 : 0);
}

function parse(output) {
    const records = [];
    const lines = String(output || "").split("\n");
    for (let index = 0; index < lines.length && records.length < maximumProcesses; ++index) {
        const match = lines[index].trim().match(/^(\d+)\s+(\d+)\s+(\d+)\s+(\S+)\s+(\S+)\s+(\S+)\s+(.+)$/);
        if (!match)
            continue;
        const pid = Number(match[1]);
        const rssKiB = Number(match[3]);
        const cpuTimeSeconds = seconds(match[6]);
        const elapsedSeconds = seconds(match[5]);
        if (!Number.isSafeInteger(pid) || pid < 1 || !Number.isFinite(cpuTimeSeconds) || !Number.isFinite(elapsedSeconds) || !Number.isFinite(rssKiB))
            continue;
        records.push({
            pid: pid,
            parentPid: Number(match[2]),
            name: match[7].slice(0, 64),
            cpuPercent: 0,
            cpuTimeSeconds: cpuTimeSeconds,
            elapsedSeconds: elapsedSeconds,
            rssKiB: Math.max(0, rssKiB),
            state: match[4].slice(0, 8),
            elapsed: match[5].slice(0, 24)
        });
    }
    return records;
}

function withCpuRates(current, previous, elapsedMs) {
    const prior = new Map((Array.isArray(previous) ? previous : []).map(record => [record.pid, record]));
    return (Array.isArray(current) ? current : []).map(record => {
        const before = prior.get(record.pid);
        const valid = before && elapsedMs > 0 && record.elapsedSeconds >= before.elapsedSeconds && record.cpuTimeSeconds >= before.cpuTimeSeconds;
        const cpuPercent = valid ? Math.round((record.cpuTimeSeconds - before.cpuTimeSeconds) * 1000000 / elapsedMs) / 10 : 0;
        return Object.assign({}, record, {
            cpuPercent: cpuPercent
        });
    });
}

function stateLabel(state) {
    const code = String(state || "")[0];
    return ({
            R: "Running",
            S: "Sleeping",
            D: "Waiting",
            T: "Stopped",
            Z: "Zombie",
            I: "Idle"
        })[code] || "Unknown";
}

function visible(records, sortMode, query) {
    const search = String(query || "").trim().toLocaleLowerCase().slice(0, 80);
    const selected = (Array.isArray(records) ? records : []).filter(record => !search || String(record.pid).includes(search) || record.name.toLocaleLowerCase().includes(search));
    selected.sort((left, right) => sortMode === "memory" ? right.rssKiB - left.rssKiB || right.cpuPercent - left.cpuPercent || left.pid - right.pid : right.cpuPercent - left.cpuPercent || right.rssKiB - left.rssKiB || left.pid - right.pid);
    return selected.slice(0, maximumVisible);
}

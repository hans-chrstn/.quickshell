.pragma library

function parse(output) {
    const text = String(output || "");
    const cpuLine = text.match(/^cpu\s+(.+)$/m);
    const values = cpuLine ? cpuLine[1].trim().split(/\s+/).slice(0, 8).map(Number) : [];
    const memoryTotal = Number(text.match(/^MemTotal:\s+(\d+)\s+kB$/m)?.[1] || 0);
    const memoryAvailable = Number(text.match(/^MemAvailable:\s+(\d+)\s+kB$/m)?.[1] || 0);
    const logicalCpuCount = Math.max(1, (text.match(/^cpu\d+\s/gm) || []).length);
    if (values.length < 4 || values.some(value => !Number.isFinite(value) || value < 0) || memoryTotal <= 0 || memoryAvailable < 0)
        return null;
    return {
        totalTicks: values.reduce((sum, value) => sum + value, 0),
        idleTicks: values[3] + (values[4] || 0),
        logicalCpuCount: logicalCpuCount,
        memoryTotalKiB: memoryTotal,
        memoryUsedKiB: Math.max(0, memoryTotal - Math.min(memoryTotal, memoryAvailable))
    };
}

function cpuPercent(previous, current) {
    if (!previous || !current)
        return -1;
    const total = current.totalTicks - previous.totalTicks;
    const idle = current.idleTicks - previous.idleTicks;
    return total > 0 ? Math.max(0, Math.min(100, (total - idle) / total * 100)) : -1;
}

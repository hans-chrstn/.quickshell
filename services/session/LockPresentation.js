function groups(entries, maximumGroups = 3, maximumEntries = 4) {
    const result = [];
    for (const notice of Array.isArray(entries) ? entries : []) {
        const source = String(notice?.source || "Notification");
        let group = result.find(candidate => candidate.source === source);
        if (!group) {
            if (result.length >= maximumGroups)
                continue;
            group = {
                key: "source:" + source.toLocaleLowerCase(),
                source: source,
                count: 0,
                entries: [],
                items: []
            };
            result.push(group);
        }
        group.count = Math.min(999, group.count + Math.max(1, Math.min(999, Number(notice?.occurrenceCount) || 1)));
        if (group.entries.length < maximumEntries)
            group.entries.push({
                id: String(notice?.id || ""),
                title: String(notice?.title || "Notification")
            });
        if (group.items.length < maximumEntries)
            group.items.push({
                id: String(notice?.id || ""),
                title: String(notice?.title || "Notification"),
                source: source,
                icon: String(notice?.icon || ""),
                message: "",
                latestAtMs: Number(notice?.latestAtMs) || 0
            });
    }
    return result;
}

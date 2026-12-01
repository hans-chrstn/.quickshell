function fromCatalog(text, fallback) {
    try {
        const parsed = JSON.parse(String(text || ""));
        const valid = (Array.isArray(parsed) ? parsed : []).filter(item => typeof item.id === "string" && item.id.length > 0 && typeof item.name === "string" && item.name.length > 0 && Array.isArray(item.command) && item.command.length > 0 && item.command.every(part => typeof part === "string" && part.length > 0));
        const unique = [];
        const ids = new Set();
        for (const item of valid) {
            if (ids.has(item.id))
                continue;
            ids.add(item.id);
            unique.push({
                id: item.id,
                name: item.name,
                command: item.command.slice()
            });
        }
        return unique.length > 0 ? unique : fallback;
    } catch (error) {
        return fallback;
    }
}

function savedChoice(text, sessions) {
    try {
        const saved = JSON.parse(String(text || ""));
        const id = typeof saved.sessionId === "string" && sessions.some(item => item.id === saved.sessionId) ? saved.sessionId : sessions[0]?.id || "";
        return {
            username: typeof saved.username === "string" ? saved.username.slice(0, 128) : "",
            sessionId: id
        };
    } catch (error) {
        return {
            username: "",
            sessionId: sessions[0]?.id || ""
        };
    }
}

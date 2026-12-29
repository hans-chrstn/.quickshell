.pragma library

function prefix(value, fallback) {
    const cleaned = String(value ?? "").trim().slice(0, 8);
    return cleaned.length > 0 ? cleaned : fallback;
}

function route(query, commandPrefix, webPrefix) {
    const raw = String(query ?? "");
    const command = prefix(commandPrefix, ">");
    const web = prefix(webPrefix, "?b");
    const matches = [
        {
            kind: "command",
            prefix: command
        },
        {
            kind: "web",
            prefix: web
        }
    ].sort((left, right) => right.prefix.length - left.prefix.length);
    for (const match of matches) {
        if (raw.startsWith(match.prefix))
            return {
                kind: match.kind,
                value: raw.slice(match.prefix.length).trim()
            };
    }
    return {
        kind: "search",
        value: raw.trim()
    };
}

function searchUrl(template, query) {
    const pattern = String(template ?? "").trim();
    if (!/^https:\/\/[^\s]+\{query\}[^\s]*$/i.test(pattern))
        return "";
    return pattern.replace("{query}", encodeURIComponent(String(query ?? "")));
}

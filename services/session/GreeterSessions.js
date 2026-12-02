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
        const customCommand = saved.sessionId === "custom" && validCommand(saved.command) ? saved.command.slice() : [];
        const id = typeof saved.sessionId === "string" && sessions.some(item => item.id === saved.sessionId) ? saved.sessionId : sessions[0]?.id || "";
        return {
            username: typeof saved.username === "string" ? saved.username.slice(0, 128) : "",
            sessionId: customCommand.length > 0 ? "custom" : id || "custom",
            customCommandText: customCommand.length > 0 ? formatCommand(customCommand) : ""
        };
    } catch (error) {
        return {
            username: "",
            sessionId: sessions[0]?.id || "custom",
            customCommandText: ""
        };
    }
}

function validCommand(command) {
    return Array.isArray(command) && command.length > 0 && command.length <= 32 && command.every(part => typeof part === "string" && part.length > 0 && part.length <= 512 && !/[\x00-\x1f]/.test(part));
}

function parseCommand(text) {
    const input = String(text || "").trim();
    if (!input)
        return {
            command: [],
            error: "Enter a session command"
        };
    if (input.length > 2048 || /[\x00-\x1f]/.test(input))
        return {
            command: [],
            error: "Command is too long or contains a line break"
        };
    const command = [];
    let current = "";
    let quote = "";
    let escaped = false;
    let started = false;
    for (const character of input) {
        if (escaped) {
            current += character;
            escaped = false;
            started = true;
        } else if (character === "\\" && quote !== "'") {
            escaped = true;
            started = true;
        } else if (quote && character === quote) {
            quote = "";
        } else if (!quote && (character === "'" || character === '"')) {
            quote = character;
            started = true;
        } else if (!quote && /\s/.test(character)) {
            if (started) {
                command.push(current);
                current = "";
                started = false;
            }
        } else {
            current += character;
            started = true;
        }
    }
    if (escaped || quote)
        return {
            command: [],
            error: "Close the quote or escape"
        };
    if (started)
        command.push(current);
    if (!validCommand(command))
        return {
            command: [],
            error: "Use up to 32 nonempty arguments"
        };
    return {
        command: command,
        error: ""
    };
}

function formatCommand(command) {
    return validCommand(command) ? command.map(part => /^[A-Za-z0-9_./:+=@%-]+$/.test(part) ? part : '"' + part.replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"').join(" ") : "";
}

function commandPreview(command) {
    if (!validCommand(command))
        return "";
    return command.map(part => part.startsWith("/nix/store/") ? part.slice(part.lastIndexOf("/") + 1) : part).join(" ");
}

.pragma library

function normalizedRule(value) {
    const appId = String(value?.appId || "").trim();
    if (!/^[A-Za-z0-9._-]{1,120}$/.test(appId))
        return null;
    const workspaceId = Number(value?.workspaceId || 0);
    const workspace = Number.isInteger(workspaceId) && workspaceId >= 0 && workspaceId <= 100 ? workspaceId : 0;
    const screenName = String(value?.screenName || "").trim();
    if (screenName && !/^[A-Za-z0-9._-]{1,80}$/.test(screenName))
        return null;
    const floating = value?.floating === true;
    const width = Number(value?.width || 0);
    const height = Number(value?.height || 0);
    const sized = floating && Number.isInteger(width) && Number.isInteger(height) && width >= 200 && width <= 4000 && height >= 120 && height <= 3000;
    if (!floating && !workspace && !screenName && value?.noInitialFocus !== true)
        return null;
    return {
        appId: appId,
        workspaceId: workspace,
        screenName: screenName,
        floating: floating,
        width: sized ? width : 0,
        height: sized ? height : 0,
        noInitialFocus: value?.noInitialFocus === true
    };
}

function normalizedRules(values) {
    const result = [];
    const seen = new Set();
    for (const entry of Array.isArray(values) ? values : []) {
        const rule = normalizedRule(entry);
        if (rule && !seen.has(rule.appId)) {
            seen.add(rule.appId);
            result.push(rule);
        }
        if (result.length >= 12)
            break;
    }
    return result;
}

function matchingWindows(rule, windows) {
    return (windows || []).filter(window => window.appId === rule?.appId);
}

function description(rule) {
    if (!rule)
        return "Choose a window behavior.";
    const parts = [];
    if (rule.workspaceId)
        parts.push("open on workspace " + rule.workspaceId);
    if (rule.screenName)
        parts.push("open on " + rule.screenName);
    if (rule.floating)
        parts.push(rule.width ? "float at " + rule.width + " × " + rule.height : "float");
    if (rule.noInitialFocus)
        parts.push("leave focus where it is");
    return rule.appId + " will " + parts.join(", ") + ". New windows use this rule after Apply.";
}

function luaPattern(appId) {
    return "^" + appId.replace(/[.\-]/g, match => "%" + match) + "$";
}

function luaProgram(rules, generation) {
    const normalized = normalizedRules(rules);
    const suffix = String(Math.max(0, Number(generation) || 0)).replace(/[^0-9]/g, "").slice(0, 16);
    const entries = normalized.map((rule, index) => {
        const fields = ['name="inspire-window-' + suffix + "-" + index + '",match={class="' + luaPattern(rule.appId) + '"}'];
        if (rule.workspaceId)
            fields.push("workspace=" + rule.workspaceId);
        if (rule.screenName)
            fields.push('monitor="' + rule.screenName + '"');
        if (rule.floating)
            fields.push("float=true");
        if (rule.width)
            fields.push('size="' + rule.width + " " + rule.height + '"');
        if (rule.noInitialFocus)
            fields.push("no_initial_focus=true");
        return "hl.window_rule({" + fields.join(",") + "})";
    });
    return "local old=_G.inspire_window_rules or {}; local nextRules={}; local ok,err=pcall(function() " + entries.map((entry, index) => "nextRules[" + (index + 1) + "]=" + entry).join("; ") + " end); if not ok then for _,rule in ipairs(nextRules) do pcall(function() rule:set_enabled(false) end) end; error(err) end; for _,rule in ipairs(old) do pcall(function() rule:set_enabled(false) end) end; _G.inspire_window_rules=nextRules";
}

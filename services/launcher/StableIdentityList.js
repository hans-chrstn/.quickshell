.pragma library

const states = new Map();

function stabilize(scope, context, items) {
    const key = String(scope || "");
    const next = Array.isArray(items) ? items : [];
    const identities = next.map(item => String(item?.id || ""));
    const identitySet = identities.slice().sort().join("\u0000");
    const previous = states.get(key);
    if (previous && previous.context === context && previous.identitySet === identitySet)
        return previous.items;
    states.set(key, {
        context: context,
        identitySet: identitySet,
        items: next
    });
    return next;
}

function clear(scope) {
    states.delete(String(scope || ""));
}

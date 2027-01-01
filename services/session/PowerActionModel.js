.pragma library

const actions = [
    {
        id: "suspend",
        title: "Sleep",
        detail: "Suspend this computer",
        glyph: "sleep"
    },
    {
        id: "logout",
        title: "Log out",
        detail: "End this desktop session",
        glyph: "logout"
    },
    {
        id: "restart",
        title: "Restart",
        detail: "Restart this computer",
        glyph: "refresh"
    },
    {
        id: "poweroff",
        title: "Shut down",
        detail: "Turn off this computer",
        glyph: "power"
    }
];

function allActions() {
    return actions;
}

function action(actionId) {
    return actions.find(item => item.id === actionId) || null;
}

function select(currentId, nextId) {
    return action(nextId) ? currentId === nextId ? "" : nextId : currentId;
}

function confirmation(actionId) {
    const selected = action(actionId);
    if (!selected)
        return "";
    return selected.id === "logout" ? "Log out of this session?" : selected.id === "suspend" ? "Put this computer to sleep?" : selected.title + " this computer?";
}

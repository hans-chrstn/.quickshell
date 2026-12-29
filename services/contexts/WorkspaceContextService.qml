pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.audio
import qs.services.config
import qs.services.notifications
import qs.services.wallpaper
import qs.services.windows
import "WorkspaceContextModel.js" as ContextModel
import "../windows/WindowModel.js" as WindowModel

Singleton {
    id: root

    property var lastResult: null
    property string pendingId: ""
    readonly property var contexts: ConfigService.workspaceContexts
    readonly property var screenNames: Quickshell.screens.map(screen => screen.name)
    readonly property var audioSceneIds: AudioService.scenes.map(scene => scene.id)

    function contextFor(id) {
        return contexts.find(context => context.id === id) || null;
    }

    function capture(name) {
        WindowService.refresh();
        const placements = WindowService.windows.map(window => {
            const screen = Quickshell.screens.find(candidate => candidate.name === window.screenName);
            const rectangle = WindowModel.cueRectangle(window, screen);
            return {
                appId: window.appId,
                title: window.title,
                screenName: window.screenName,
                workspaceId: window.workspaceId,
                preview: rectangle && screen ? {
                    x: rectangle.x / screen.width,
                    y: rectangle.y / screen.height,
                    width: rectangle.width / screen.width,
                    height: rectangle.height / screen.height
                } : null
            };
        }).filter(placement => placement.appId && placement.workspaceId > 0).slice(0, 32);
        const wallpapers = ({});
        for (const screenName of screenNames) {
            const path = WallpaperAssignmentService.wallpaperForScreen(screenName);
            if (path)
                wallpapers[screenName] = path;
        }
        const result = ContextModel.create(name, placements, wallpapers, NotificationService.doNotDisturb, contexts);
        if (!result)
            return null;
        ConfigService.setWorkspaceContexts(result.contexts);
        return result.context;
    }

    function update(id, changes) {
        const result = ContextModel.update(id, changes, contexts);
        if (!result)
            return false;
        return ConfigService.setWorkspaceContexts(result.contexts);
    }

    function remove(id) {
        if (!contextFor(id))
            return false;
        return ConfigService.setWorkspaceContexts(contexts.filter(context => context.id !== id));
    }

    function plan(id) {
        return ContextModel.plan(contextFor(id), WindowService.windows, screenNames, audioSceneIds);
    }

    function activate(id) {
        const intended = plan(id);
        if (!intended)
            return false;
        const failed = intended.missing.slice();
        const context = intended.context;
        if (context.audioSceneId && intended.audioSceneAvailable) {
            const audioResult = AudioService.activateAudioScene(context.audioSceneId);
            if (!audioResult.accepted)
                failed.push("Audio scene");
        }
        if (context.doNotDisturb !== null)
            NotificationService.setDoNotDisturb(context.doNotDisturb);
        for (const [screenName, path] of Object.entries(context.wallpapers)) {
            if (screenNames.includes(screenName) && !WallpaperAssignmentService.setForScreen(screenName, path))
                failed.push("Wallpaper · " + screenName);
        }
        for (const change of intended.changes) {
            const command = ContextModel.moveCommand(change.address, change.workspaceId, Hyprland.usingLua);
            if (command)
                Hyprland.dispatch(command);
            else
                failed.push(change.appId);
        }
        pendingId = id;
        lastResult = {
            id: id,
            status: intended.changes.length ? "checking" : failed.length ? "partial" : "applied",
            moved: 0,
            skipped: failed
        };
        if (intended.changes.length) {
            WindowService.refresh();
            confirmationTimer.restart();
        } else {
            pendingId = "";
        }
        return true;
    }

    function snapshot() {
        return {
            count: contexts.length,
            contexts: contexts.map(context => ({
                        id: context.id,
                        name: context.name,
                        windows: context.placements.length,
                        audioSceneId: context.audioSceneId,
                        doNotDisturb: context.doNotDisturb
                    })),
            lastResult: lastResult
        };
    }

    Timer {
        id: confirmationTimer
        interval: 400
        onTriggered: {
            if (!root.pendingId)
                return;
            const planned = root.plan(root.pendingId);
            if (!planned) {
                root.pendingId = "";
                return;
            }
            const skipped = root.lastResult?.skipped || [];
            root.lastResult = {
                id: root.pendingId,
                status: planned.changes.length || skipped.length ? "partial" : "applied",
                satisfied: Math.max(0, planned.context.placements.length - planned.changes.length - planned.missing.length),
                skipped: skipped.concat(planned.changes.map(change => change.appId + " · workspace"))
            };
            root.pendingId = "";
        }
    }
}

pragma Singleton

import QtQuick
import Quickshell
import qs.core
import qs.services

Singleton {
    id: root

    signal effectsCatalogRequested(bool open)
    signal effectsActionsRequested
    signal effectsSelectPluginRequested(string id)
    signal effectsFileRequested(string action)
    property bool opened: false
    property bool closing: false
    property string targetScreenName: ""
    property string currentPage: "levels"
    property string effectsSection: "chain"
    property string effectsPipeline: "output"
    readonly property var pages: ["levels", "output", "input", "apps", "scenes", "effects"]

    function syncInventoryDemand() {
        const active = opened || closing;
        AudioService.setInventoryConsumer("audio-panel.inventory", active && (["output", "input", "apps", "scenes"].includes(currentPage) || currentPage === "effects" && ["exclusions", "tools", "presets"].includes(effectsSection)));
        EasyEffectsService.setConsumer("audio-panel.effects", active && ["scenes", "effects"].includes(currentPage));
    }

    onOpenedChanged: syncInventoryDemand()
    onClosingChanged: syncInventoryDemand()
    onCurrentPageChanged: syncInventoryDemand()
    onEffectsSectionChanged: syncInventoryDemand()

    function open(preferredScreenName) {
        closeTimer.stop();
        const resolvedScreen = ScreenService.resolve(preferredScreenName || "");
        if (resolvedScreen.length === 0)
            return false;
        targetScreenName = resolvedScreen;
        opened = true;
        closing = false;
        return true;
    }

    function close() {
        if (!opened || closing)
            return false;
        closing = true;
        opened = false;
        closeTimer.restart();
        return true;
    }

    function selectPage(pageId) {
        const requested = String(pageId || "").trim();
        if (!pages.includes(requested) || requested === currentPage)
            return false;
        currentPage = requested;
        return true;
    }

    function selectEffectsSection(section) {
        const requested = String(section || "").trim();
        if (!["chain", "presets", "tools", "exclusions"].includes(requested) || requested === effectsSection)
            return false;
        effectsSection = requested;
        return true;
    }

    function selectEffectsPipeline(pipeline) {
        const requested = String(pipeline || "").trim();
        if (!["output", "input"].includes(requested) || requested === effectsPipeline)
            return false;
        effectsPipeline = requested;
        return true;
    }

    function showEffectsCatalog(open) {
        if (!opened || currentPage !== "effects" || effectsSection !== "chain")
            return false;
        effectsCatalogRequested(open === true);
        return true;
    }

    function showEffectsActions() {
        if (!opened || currentPage !== "effects" || effectsSection !== "chain")
            return false;
        effectsActionsRequested();
        return true;
    }

    function selectEffectsPlugin(id) {
        if (!opened || currentPage !== "effects" || effectsSection !== "chain" || String(id || "").length === 0)
            return false;
        effectsSelectPluginRequested(id);
        return true;
    }

    function showEffectsFile(action) {
        if (!opened || currentPage !== "effects" || effectsSection !== "chain" || !["import-apo", "import-graphic", "export-apo", "import-impulse", "import-model"].includes(action))
            return false;
        effectsFileRequested(action);
        return true;
    }

    function toggle(preferredScreenName) {
        return opened ? close() : open(preferredScreenName);
    }

    function snapshot() {
        return {
            opened: opened,
            closing: closing,
            targetScreenName: targetScreenName,
            currentPage: currentPage,
            effectsSection: effectsSection,
            effectsPipeline: effectsPipeline
        };
    }

    Timer {
        id: closeTimer
        interval: Design.moduleHandoffDuration
        onTriggered: {
            root.closing = false;
            root.currentPage = "levels";
            root.targetScreenName = "";
        }
    }
}

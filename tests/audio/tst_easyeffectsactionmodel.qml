import QtQuick
import QtTest
import "../../services/audio/EasyEffectsActionModel.js" as Actions

TestCase {
    name: "EasyEffectsActionModel"

    function test_equalizersExposeFileAndBandActions() {
        for (const id of ["equalizer", "midside_equalizer"])
            compare(Actions.actions(id).map(action => action.id), ["flat", "frequencies", "sort", "import-apo", "import-graphic", "export-apo", "reset"]);
    }

    function test_nativeQuickTogglesAndHistoryAreEffectSpecific() {
        compare(Actions.quickFields("pitch"), ["quickSeek", "antiAlias"]);
        compare(Actions.actions("pitch").map(action => action.id), ["toggle:quickSeek", "toggle:antiAlias", "reset-history", "reset"]);
        compare(Actions.quickFields("limiter"), ["gainBoost", "alr"]);
        compare(Actions.actions("convolver").map(action => action.id), ["toggle:autogain", "import-impulse", "reset"]);
        compare(Actions.actions("rnnoise").map(action => action.id), ["toggle:useStandardModel", "import-model", "reset"]);
        compare(Actions.actions("compressor").map(action => action.id), ["toggle:sidechainListen", "toggle:stereoSplit", "reset"]);
        compare(Actions.quickFields("crystalizer"), ["oversampling", "adaptiveIntensity", "useFixedQuantum"]);
        compare(Actions.actions("filter").map(action => action.id), ["reset"]);
    }
}

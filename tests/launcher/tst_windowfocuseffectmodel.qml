import QtQuick
import QtTest
import "../../services/windows/WindowFocusEffectModel.js" as EffectModel

TestCase {
    name: "WindowFocusEffectModel"

    function test_builtinsAndOff() {
        compare(EffectModel.find("off", []), null);
        compare(EffectModel.find("reveal", []).kind, "reveal");
        compare(EffectModel.find("missing", []).id, "reveal");
        verify(EffectModel.validId("trace", []));
        verify(EffectModel.validId("sweep", []));
        verify(EffectModel.validId("sway", []));
        verify(!EffectModel.validId("unknown", []));
        compare(EffectModel.resolved("off", [], "#ff8800"), null);
        compare(EffectModel.resolved("reveal", [], "#f80").outlineColor, "#ff8800");
        compare(EffectModel.normalizedColor("invalid"), "");
    }

    function test_customPresetsAreBoundedAndSafe() {
        const result = EffectModel.create("Work cue", "trace", []);
        verify(result !== null);
        compare(result.preset.id, "custom-work-cue");
        compare(result.preset.kind, "trace");
        const edited = EffectModel.update(result.preset.id, {
            duration: 5000,
            wash: -1,
            washColor: "#F28",
            outline: 90,
            outlineColor: "red",
            outlineOpacity: 2,
            spread: 2
        }, result.presets);
        compare(edited.preset.duration, 1400);
        compare(edited.preset.wash, 0);
        compare(edited.preset.outline, 6);
        compare(edited.preset.washColor, "#ff2288");
        compare(edited.preset.outlineColor, "");
        compare(edited.preset.outlineOpacity, 1);
        compare(edited.preset.spread, 0.04);
        compare(EffectModel.remove(result.preset.id, edited.presets).length, 0);
    }

    function test_duplicateNamesGetDistinctIds() {
        const first = EffectModel.create("Trace", "trace", []);
        const second = EffectModel.create("Trace", "trace", first.presets);
        compare(second.preset.id, "custom-trace-2");
        compare(EffectModel.normalizedCustoms([first.preset, first.preset,
            {
                id: "custom-bad!",
                name: "Bad"
            }
        ]).length, 1);
    }

    function test_fullWindowStylesSurvivePersistence() {
        for (const kind of ["sweep", "sway"]) {
            const created = EffectModel.create(kind, kind, []);
            compare(created.preset.kind, kind);
            compare(EffectModel.normalizedCustoms(JSON.parse(JSON.stringify(created.presets)))[0].kind, kind);
        }
    }
}

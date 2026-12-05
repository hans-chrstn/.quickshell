import QtQuick
import QtTest
import "../../services/audio/EasyEffectsExclusionModel.js" as Exclusions

TestCase {
    name: "EasyEffectsExclusionModel"

    function test_listsLiveNodeNamesAndRetainsSavedExclusions() {
        const nodes = [
            {
                role: "playback-stream",
                name: "WEBRTC VoiceEngine",
                applicationName: "Discord\nVoice"
            },
            {
                role: "playback-stream",
                name: "WEBRTC VoiceEngine",
                applicationName: "Discord"
            },
            {
                role: "recording-stream",
                name: "Recorder",
                applicationName: "Recorder"
            },
            {
                role: "playback-stream",
                name: "Glide",
                applicationName: "Glide"
            }
        ];
        const rows = Exclusions.rows(nodes, "output", ["WEBRTC VoiceEngine", "Old app"]);
        compare(rows.length, 3);
        compare(rows[0].name, "WEBRTC VoiceEngine");
        compare(rows[0].label, "Discord Voice");
        compare(rows[0].excluded, true);
        compare(rows[1].name, "Glide");
        compare(rows[1].excluded, false);
        compare(rows[2].name, "Old app");
        compare(rows[2].active, false);
        compare(Exclusions.rows(nodes, "input", []).map(row => row.name), ["Recorder"]);
    }

    function test_omitsInvalidStreamNames() {
        const rows = Exclusions.rows([
            {
                role: "playback-stream",
                name: ""
            },
            {
                role: "playback-stream",
                name: "bad\nname"
            },
            {
                role: "playback-stream",
                name: "good"
            }
        ], "output", []);
        compare(rows.map(row => row.name), ["good"]);
    }
}

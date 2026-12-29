import QtQuick
import QtTest
import "../../services/audio/EasyEffectsControlModel.js" as Control

TestCase {
    name: "EasyEffectsControlModel"

    function test_commandsValidateTargetsAndEncodeExclusions() {
        compare(Control.command("add-effect", "input", "compressor"), "qs_effect_add:input:compressor");
        compare(Control.command("remove-effect", "output", "filter#2"), "qs_effect_remove:output:filter#2");
        compare(Control.command("move-effect", "output", "filter#2", 1), "qs_effect_move:output:filter#2:1");
        compare(Control.command("add-exclusion", "output", "S.T.A.L.K.E.R.: Anomaly"), "qs_exclusion_add:output:S.T.A.L.K.E.R.%3A%20Anomaly");
        compare(Control.command("remove-exclusion", "input", "Mic, Test"), "qs_exclusion_remove:input:Mic%2C%20Test");
        compare(Control.command("add-effect", "invalid", "filter"), "");
        compare(Control.command("add-effect", "input", "bad:effect"), "");
        compare(Control.command("remove-effect", "input", "filter#0\n"), "");
        compare(Control.command("add-exclusion", "output", "bad\nname"), "");
    }

    function test_responseParsingRejectsMalformedData() {
        compare(Control.parseResponse("qs-ee-v1:chain,exclusions\n").code, "capability");
        compare(Control.parseResponse("error:effect-missing\n").code, "effect-missing");
        compare(Control.parseResponse("something").accepted, false);
        compare(Control.parseList("ok:filter#0,gate#1\n", "effects").items, ["filter#0", "gate#1"]);
        compare(Control.parseList("ok:S.T.A.L.K.E.R.%3A%20Anomaly,quickshell", "exclusions").items, ["S.T.A.L.K.E.R.: Anomaly", "quickshell"]);
        compare(Control.parseList("ok:filter#0,filter#0", "effects").accepted, false);
        compare(Control.parseList("ok:%GG", "exclusions").accepted, false);
    }

    function test_readbackChecksPreserveExistingChain() {
        verify(Control.containsExpected("add-effect", ["filter#0", "limiter#0"], ["filter#0", "compressor#0", "limiter#0"], "compressor#0"));
        verify(!Control.containsExpected("add-effect", ["filter#0", "limiter#0"], ["compressor#0", "limiter#0"], "compressor#0"));
        verify(Control.containsExpected("remove-effect", ["filter#0", "gate#0"], ["gate#0"], "filter#0"));
        verify(Control.containsExpected("move-effect", ["filter#0", "gate#0"], ["gate#0", "filter#0"], "filter#0", 1));
        verify(!Control.containsExpected("move-effect", ["filter#0", "gate#0"], ["gate#0", "filter#0"], "filter#0", 0));
        verify(Control.containsExpected("add-exclusion", [], ["quickshell"], "quickshell"));
        verify(Control.containsExpected("remove-exclusion", ["quickshell"], [], "quickshell"));
    }

    function test_outputRouteUsesValidatedCommandsAndReadback() {
        compare(Control.outputRouteCommand("default"), "qs_output_follow:1");
        compare(Control.outputRouteCommand("alsa_output.usb-USB Audio"), "qs_output_target:alsa_output.usb-USB%20Audio");
        compare(Control.outputRouteCommand("bad\nname"), "");
        compare(Control.parseOutputRoute("ok:0:alsa_output.usb-USB%20Audio").device, "alsa_output.usb-USB Audio");
        compare(Control.parseOutputRoute("ok:1:alsa_output.usb-USB%20Audio").followDefault, true);
        compare(Control.parseOutputRoute("error:invalid-command").accepted, false);
        compare(Control.parseOutputRoute("ok:2:device").accepted, false);
    }

    function test_devicePresetCommandsAndBoundedList() {
        compare(Control.autoloadCommand("set", "output", "Music", "alsa_output.usb-USB Audio"), "qs_autoload_set:output:Music:alsa_output.usb-USB%20Audio");
        compare(Control.autoloadCommand("set", "output", "Music (Desk)", "sink"), "qs_autoload_set:output:Music%20(Desk):sink");
        compare(Control.autoloadCommand("remove", "input", "Voice", "alsa_input.Mic", "Analog Stereo"), "qs_autoload_remove:input:Voice:alsa_input.Mic:Analog%20Stereo");
        compare(Control.autoloadCommand("set", "output", "../bad", "sink"), "");
        compare(Control.savePresetCommand("output", "Music (Desk)"), "qs_preset_save:output:Music%20(Desk)");
        compare(Control.savePresetCommand("output", ".hidden"), "");
        const encoded = encodeURIComponent(JSON.stringify([
            {
                device: "sink",
                "device-description": "Speakers",
                "device-profile": "Analog Stereo",
                "preset-name": "Music"
            }
        ]));
        const parsed = Control.parseAutoloadList("ok:" + encoded);
        verify(parsed.accepted);
        compare(parsed.items, [
            {
                device: "sink",
                description: "Speakers",
                route: "Analog Stereo",
                preset: "Music"
            }
        ]);
        verify(!Control.parseAutoloadList("ok:%GG").accepted);
    }

    function test_effectActionsAndFilesValidateTargets() {
        compare(Control.parseResponse("qs-ee-v1:chain,exclusions,effect-actions,effect-files").payload, "chain,exclusions,effect-actions,effect-files");
        compare(Control.effectActionCommand("output", "equalizer#0", "sort"), "qs_effect_action:output:equalizer#0:sort");
        compare(Control.effectActionCommand("input", "rnnoise#1", "reset"), "qs_effect_action:input:rnnoise#1:reset");
        compare(Control.effectActionCommand("output", "equalizer#0", "delete"), "");
        compare(Control.effectFileCommand("output", "equalizer#0", "import-apo", "/tmp/filters.txt"), "qs_effect_file:output:equalizer#0:import-apo:%2Ftmp%2Ffilters.txt");
        compare(Control.effectFileCommand("input", "midside_equalizer#2", "export-apo", "/tmp/left right.txt"), "qs_effect_file:input:midside_equalizer#2:export-apo:%2Ftmp%2Fleft%20right.txt");
        compare(Control.effectFileCommand("output", "convolver#0", "import-impulse", "/tmp/room.wav"), "qs_effect_file:output:convolver#0:import-impulse:%2Ftmp%2Froom.wav");
        compare(Control.effectFileCommand("input", "rnnoise#0", "import-model", "/tmp/voice.rnnn"), "qs_effect_file:input:rnnoise#0:import-model:%2Ftmp%2Fvoice.rnnn");
        compare(Control.effectFileCommand("input", "convolver#0", "import-model", "/tmp/voice.rnnn"), "");
        compare(Control.effectFileCommand("input", "compressor#0", "import-apo", "/tmp/a.txt"), "");
        compare(Control.effectFileCommand("input", "equalizer#0", "import-apo", "relative.txt"), "");
        compare(Control.effectFileCommand("input", "equalizer#0", "import-apo", "/tmp/a.png"), "");
    }
}

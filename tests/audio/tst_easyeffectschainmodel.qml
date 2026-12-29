import QtQuick
import QtTest
import "../../services/audio/EasyEffectsChainModel.js" as ChainModel

TestCase {
    name: "EasyEffectsChainModel"

    function test_chainOrderAndStableIds() {
        const parsed = ChainModel.fromConfig("[StreamInputs]\nplugins=filter#0,gate#0,filter#0,bad:name,eq#1\n[StreamOutputs]\nplugins=bass_enhancer#0,bass_loudness#0\n");
        compare(parsed.input.map(item => item.id), ["input:filter#0", "input:gate#0", "input:eq#1"]);
        compare(parsed.output.map(item => item.id), ["output:bass_enhancer#0", "output:bass_loudness#0"]);
        compare(parsed.input[1].order, 1);
        compare(parsed.output[0].name, "Bass Enhancer");
    }

    function test_schemaAndValueValidation() {
        const catalog = ChainModel.parsePropertyCatalog("| **compressor** | `threshold` | Double | `-12` |\n| **equalizer** | `numBands` | Int | `32` |\n| **compressor** | `bypass` | Bool | `false` |\n");
        compare(ChainModel.propertyField("compressor", "threshold", catalog).type, "double");
        compare(ChainModel.propertyField("equalizer", "numBands", catalog).type, "int");
        compare(ChainModel.propertyField("compressor", "bypass", catalog).type, "bool");
        compare(ChainModel.propertyField("unknown", "threshold", catalog), null);
        verify(ChainModel.parseProperty("true\n", "bool").value);
        compare(ChainModel.parseProperty("-12.5\n", "double").value, -12.5);
        verify(!ChainModel.parseProperty("1.5", "int").valid);
        verify(!ChainModel.parseProperty("NaN", "double").valid);
        verify(!ChainModel.parseProperty("999999999", "double").valid);
        verify(ChainModel.sameProperty(1.5, 1.50000001, "double"));
    }

    function test_pinnedPropertyCatalogSupportsChoicesAndEqualizerBands() {
        const source = "| **autogain** | `target` | Double | `-23` |\n| **autogain** | `reference` | Enum | `3` <br><small>(Choices: 0: `Momentary`, 1: `Geometric Mean (MSI)`)</small> |\n| **autogain** | `forceSilence` | Bool | `false` |\n| **level_meter** | `state` | Bool | `true` |\n| **equalizer** | `bypass` | Bool | `false` |\n";
        const catalog = ChainModel.parsePropertyCatalog(source);
        compare(ChainModel.propertyFields("autogain", catalog).length, 3);
        compare(ChainModel.propertyField("autogain", "reference", catalog).choices[1].label, "Geometric Mean (MSI)");
        compare(ChainModel.propertyFields("level_meter", catalog).map(field => field.name), ["state"]);
        compare(ChainModel.propertyField("equalizer", "left:band4Gain", catalog, 4, "left").type, "double");
        compare(ChainModel.propertyFields("equalizer", catalog, 4, "left").slice(0, 3).map(field => field.name), ["left:band4Frequency", "left:band4Gain", "left:band4Q"]);
        compare(ChainModel.propertyField("equalizer", "right:band4Gain", catalog, 4, "left"), null);
        catalog.midside_equalizer = [
            {
                name: "numBands",
                label: "Bands",
                unit: "",
                type: "int",
                choices: []
            }
        ];
        compare(ChainModel.propertyField("midside_equalizer", "mid:band4Gain", catalog, 4, "mid").type, "double");
        compare(ChainModel.propertyField("midside_equalizer", "left:band4Gain", catalog, 4, "mid"), null);
        verify(ChainModel.parseProperty("Effect model", "string").valid);
        verify(!ChainModel.parseProperty("bad:value", "string").valid);
        verify(!ChainModel.parseProperty("1.5", "enum").valid);
    }

    function test_equalizerControlsCoverBothChannelsAndPipelines() {
        const stereo = ChainModel.equalizerGlobalFields("equalizer");
        const midside = ChainModel.equalizerGlobalFields("midside_equalizer");
        compare(stereo.map(field => field.name), ["inputGain", "outputGain", "mode", "decramp", "numBands", "balance", "pitchLeft", "pitchRight"]);
        compare(midside.map(field => field.name).slice(-2), ["pitchMid", "pitchSide"]);
        compare(stereo.find(field => field.name === "mode").choices.length, 7);
        compare(stereo.find(field => field.name === "decramp").choices.length, 6);
        compare(stereo.find(field => field.name === "numBands").slider.maximum, 32);
        compare(ChainModel.equalizerBandFields(0, "left").find(field => field.label === "Frequency").slider.logarithmic, true);
        const catalog = ChainModel.parsePropertyCatalog("| **equalizer** | `inputGain` | Double | `0` |\n| **equalizer** | `mode` | Enum | `0` |\n");
        compare(ChainModel.propertyField("equalizer", "inputGain", catalog).slider.minimum, -36);
        compare(ChainModel.propertyField("equalizer", "mode", catalog).choices[6].label, "MP SPM");
    }

    function test_effectCatalogMatchesPinnedEasyEffectsSource() {
        const catalog = ChainModel.effectCatalog();
        compare(catalog.length, 33);
        verify(catalog.includes("deepfilternet"));
        verify(catalog.includes("voice_suppressor"));
        compare(ChainModel.pluginName("deepfilternet"), "Deep Noise Remover");
        compare(ChainModel.pluginName("rnnoise"), "Noise Reduction");
        compare(ChainModel.searchEffects(catalog, "noise"), ["deepfilternet", "rnnoise"]);
        compare(ChainModel.searchEffects(catalog, "bass"), ["bass_enhancer", "bass_loudness"]);
    }

    function test_readOnlyExclusionsFromStockConfiguration() {
        const parsed = ChainModel.exclusionsFromConfig("[StreamInputs]\nblocklist=Mic,Firefox\n[StreamOutputs]\nblocklist=quickshell,Chromium,quickshell\n");
        compare(parsed.input, ["Mic", "Firefox"]);
        compare(parsed.output, ["quickshell", "Chromium"]);
    }
}

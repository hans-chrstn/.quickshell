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
        compare(ChainModel.propertyField("compressor", "threshold").type, "double");
        compare(ChainModel.propertyField("equalizer", "numBands").type, "int");
        compare(ChainModel.propertyField("unknown", "bypass").type, "bool");
        compare(ChainModel.propertyField("unknown", "threshold"), null);
        verify(ChainModel.parseProperty("true\n", "bool").value);
        compare(ChainModel.parseProperty("-12.5\n", "double").value, -12.5);
        verify(!ChainModel.parseProperty("1.5", "int").valid);
        verify(!ChainModel.parseProperty("NaN", "double").valid);
        verify(!ChainModel.parseProperty("999999999", "double").valid);
        verify(ChainModel.sameProperty(1.5, 1.50000001, "double"));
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

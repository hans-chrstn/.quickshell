import QtQuick
import QtTest
import "../../components/ColorWheelModel.js" as ColorModel

TestCase {
    name: "ColorWheelModel"

    function test_hexAndColorCodes() {
        compare(ColorModel.normalizeHex("#F8A"), "#ff88aa");
        compare(ColorModel.normalizeHex("#zzzzzz"), "");
        compare(ColorModel.formats("#ff0000").rgb, "rgb(255, 0, 0)");
        compare(ColorModel.formats("#ff0000", 0.35).rgba, "rgba(255, 0, 0, 0.35)");
        compare(ColorModel.formats("#ff0000").hsl, "hsl(0, 100%, 50%)");
        compare(ColorModel.formats("#ff0000").hsv, "hsv(0, 100%, 100%)");
    }

    function test_hueAndToneRoundTrip() {
        compare(ColorModel.hexFromHsv(0, 1, 1), "#ff0000");
        compare(ColorModel.hexFromHsv(1 / 3, 1, 1), "#00ff00");
        compare(ColorModel.hexFromHsv(2 / 3, 1, 1), "#0000ff");
        compare(ColorModel.hexFromHsv(0.5, 0, 1), "#ffffff");
        compare(ColorModel.hexFromHsv(0.5, 1, 0), "#000000");
        const hsv = ColorModel.hsvFromHex("#0a84ff");
        compare(ColorModel.hexFromHsv(hsv.h, hsv.s, hsv.v), "#0a84ff");
    }

    function test_invalidColorIsRejected() {
        compare(ColorModel.rgbFromHex("red"), null);
        compare(ColorModel.formats("bad"), null);
    }
}

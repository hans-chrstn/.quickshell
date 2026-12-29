import QtQuick
import QtTest
import "../../services/display/DisplayLayoutModel.js" as Model

TestCase {
    name: "DisplayLayoutModel"

    function test_modesAndRotatedGeometry() {
        const rows = Model.normalize([
            {
                name: "DP-3",
                model: "Portrait",
                width: 1920,
                height: 1080,
                refreshRate: 74.97,
                x: 0,
                y: 0,
                scale: 1,
                transform: 3,
                availableModes: ["1920x1080@74.97Hz", "1920x1080@74.97Hz"]
            }
        ]);
        compare(rows.length, 1);
        compare(rows[0].mode, "1920x1080@74.97");
        compare(rows[0].modes.length, 1);
        compare(Model.geometry(rows[0]).width, 1080);
        compare(Model.geometry(rows[0]).height, 1920);
    }

    function test_luaRuleAcceptsOnlyKnownNumericMonitorFields() {
        const row = {
            name: "DP-1",
            mode: "1920x1080@99.65",
            x: 1080,
            y: 0,
            scale: 1,
            transform: 0,
            vrr: 0,
            colorManagement: "srgb",
            bitdepth: 8
        };
        verify(Model.luaRule(row).includes('output = "DP-1"'));
        compare(Model.luaRule(Object.assign({}, row, {
            name: 'DP-1" })'
        })), "");
        compare(Model.luaRule(Object.assign({}, row, {
            mode: "invalid"
        })), "");
        compare(Model.luaRule(Object.assign({}, row, {
            scale: 0
        })), "");
    }
}

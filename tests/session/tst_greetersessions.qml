import QtQuick
import QtTest
import "../../services/session/GreeterSessions.js" as Model

TestCase {
    name: "GreeterSessions"

    readonly property var fallback: [
        {
            id: "desktop",
            name: "Desktop",
            command: ["desktop"]
        }
    ]

    function test_catalogUsesValidDistinctCommands() {
        const rows = Model.fromCatalog(JSON.stringify([
            {
                id: "one",
                name: "One",
                command: ["/bin/one", "--flag"]
            },
            {
                id: "one",
                name: "Duplicate",
                command: ["/bin/other"]
            },
            {
                id: "bad",
                name: "Bad",
                command: [""]
            },
            {
                id: "two",
                name: "Two",
                command: ["/bin/two"]
            }
        ]), fallback);
        compare(rows.length, 2);
        compare(rows[0].command[1], "--flag");
        compare(rows[1].id, "two");
    }

    function test_invalidCatalogKeepsWorkingFallback() {
        compare(Model.fromCatalog("not json", fallback)[0].id, "desktop");
        compare(Model.fromCatalog("[]", fallback)[0].id, "desktop");
    }

    function test_lastSessionMustStillBeAllowed() {
        const allowed = [
            {
                id: "one",
                name: "One",
                command: ["one"]
            }
        ];
        compare(Model.savedChoice('{"username":"jin","sessionId":"one"}', allowed).sessionId, "one");
        compare(Model.savedChoice('{"username":"jin","sessionId":"removed","command":["bad"]}', allowed).sessionId, "one");
        compare(Model.savedChoice("invalid", allowed).username, "");
    }
}

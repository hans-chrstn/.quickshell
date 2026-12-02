import QtQuick
import QtTest
import "../../services/session/LockPresentation.js" as LockPresentation

TestCase {
    name: "LockPresentation"

    function test_groupsBySourceWithoutBodiesOrPrivateFields() {
        const result = LockPresentation.groups([
            {
                id: "1",
                source: "Mail",
                title: "First",
                body: "secret",
                actions: ["reply"]
            },
            {
                id: "2",
                source: "Mail",
                title: "Second",
                body: "another secret",
                occurrenceCount: 2
            },
            {
                id: "3",
                source: "Chat",
                title: "Hello",
                body: "private message"
            }
        ]);
        compare(result.length, 2);
        compare(result[0].source, "Mail");
        compare(result[0].count, 3);
        compare(result[0].entries.length, 2);
        compare(result[1].source, "Chat");
        verify(!JSON.stringify(result).includes("secret"));
        verify(!JSON.stringify(result).includes("private message"));
        verify(!JSON.stringify(result).includes("reply"));
    }

    function test_boundsGroupsAndTitlesWhileRetainingCounts() {
        const entries = [];
        for (let index = 0; index < 10; ++index)
            entries.push({
                id: String(index),
                source: "Mail",
                title: "Title " + index
            });
        entries.push({
            id: "x",
            source: "Chat",
            title: "Chat"
        });
        entries.push({
            id: "y",
            source: "Other",
            title: "Other"
        });
        entries.push({
            id: "z",
            source: "Fourth",
            title: "Fourth"
        });
        const result = LockPresentation.groups(entries);
        compare(result.length, 3);
        compare(result[0].count, 10);
        compare(result[0].entries.length, 4);
        compare(result[1].source, "Chat");
        compare(result[2].source, "Other");
    }

    function test_handlesMissingHistory() {
        compare(LockPresentation.groups(null).length, 0);
        const result = LockPresentation.groups([
            {}
        ]);
        compare(result[0].source, "Notification");
        compare(result[0].entries[0].title, "Notification");
    }

    function test_expandedRowsKeepAllTitlesVirtualizableAndPrivate() {
        const entries = [];
        for (let index = 0; index < 120; ++index)
            entries.push({
                id: String(index),
                source: "Mail",
                title: "Title " + index,
                body: "secret"
            });
        const groups = LockPresentation.groups(entries, 120, 120);
        const collapsed = LockPresentation.rows(groups, "");
        const expanded = LockPresentation.rows(groups, groups[0].key);
        compare(collapsed.length, 1);
        compare(expanded.length, 121);
        compare(expanded[0].kind, "header");
        compare(expanded[120].notice.title, "Title 119");
        verify(!JSON.stringify(expanded).includes("secret"));
    }
}

import QtQuick
import QtTest
import "../../services/analytics/ProcessAnalyticsModel.js" as Model

TestCase {
    name: "ProcessAnalyticsModel"

    function test_parsesBoundedProcessRows() {
        const rows = Model.parse("  42  1  10240  Sl  00:10:00  00:00:45  quickshell\n  9  1  20480  S  00:02  00:00:01  browser\ninvalid\n");
        compare(rows.length, 2);
        compare(rows[0].pid, 42);
        compare(rows[0].cpuTimeSeconds, 45);
        compare(rows[0].rssKiB, 10240);
        compare(rows[1].name, "browser");
    }

    function test_sortsAndSearchesWithoutMutatingSource() {
        const previous = Model.parse("42 1 10240 Sl 10:00 00:00:20 quickshell\n9 1 20480 S 00:02 00:00:01 browser\n");
        const current = Model.parse("42 1 10240 Sl 10:03 00:00:23 quickshell\n9 1 20480 S 00:05 00:00:01 browser\n");
        const rows = Model.withCpuRates(current, previous, 3000);
        compare(rows[0].cpuPercent, 100);
        compare(rows[1].cpuPercent, 0);
        compare(Model.visible(rows, "cpu", "")[0].pid, 42);
        compare(Model.visible(rows, "memory", "")[0].pid, 9);
        compare(Model.visible(rows, "cpu", "bro")[0].pid, 9);
        compare(Model.visible(rows, "cpu", "42")[0].pid, 42);
        compare(current[0].cpuPercent, 0);
    }

    function test_rejectsInvalidMetrics() {
        compare(Model.parse("x 1 2 S 1:00 0:00 bad\n1 0 nope S 1:00 0:00 bad\n").length, 0);
        compare(Model.withCpuRates(Model.parse("42 1 10240 Sl 00:01 00:00:01 app"), Model.parse("42 1 10240 Sl 00:10 00:00:30 app"), 3000)[0].cpuPercent, 0);
        compare(Model.stateLabel("Rsl"), "Running");
    }
}

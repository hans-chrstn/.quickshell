import QtQuick
import QtTest
import "../../services/analytics/SystemMetricsModel.js" as Model

TestCase {
    name: "SystemMetricsModel"

    function test_parseAndComputeCpuAndMemory() {
        const first = Model.parse("cpu  100 10 50 200 10 0 0 0\nMemTotal: 1000 kB\nMemAvailable: 400 kB\n");
        const second = Model.parse("cpu  140 10 70 250 10 0 0 0\nMemTotal: 1000 kB\nMemAvailable: 300 kB\n");
        verify(first !== null);
        compare(first.memoryUsedKiB, 600);
        compare(second.memoryUsedKiB, 700);
        compare(Math.round(Model.cpuPercent(first, second)), 55);
        compare(Model.cpuPercent(null, second), -1);
        compare(Model.parse("no metrics"), null);
        compare(Model.parse("cpu  100 10 50 200 10 0 0 0\ncpu0 50 5 25 100\ncpu1 50 5 25 100\nMemTotal: 1000 kB\nMemAvailable: 400 kB\n").logicalCpuCount, 2);
    }
}

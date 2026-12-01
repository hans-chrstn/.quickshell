import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components.analytics
import qs.components.scrolling
import qs.core
import qs.services.lifecycle

SettingPage {
    id: root

    property var snapshot: ({
            resources: ({}),
            adaptivePolicy: {
                enabled: false,
                plan: {
                    usedUnits: 0,
                    budgetUnits: 0
                }
            }
        })

    readonly property var rows: {
        const values = Object.keys(snapshot.resources ?? {}).map(id => snapshot.resources[id]);
        values.sort(function (left, right) {
            const leftRank = root.stateRank(left);
            const rightRank = root.stateRank(right);
            if (leftRank !== rightRank)
                return leftRank - rightRank;
            return String(left.resourceId).localeCompare(String(right.resourceId));
        });
        return values;
    }

    readonly property var summary: {
        let active = 0;
        let retained = 0;
        let eligible = 0;
        let unloaded = 0;
        for (let index = 0; index < rows.length; ++index) {
            const record = rows[index];
            if (record.active)
                ++active;
            else if (record.adaptiveCandidate)
                ++eligible;
            else if (record.loaded)
                ++retained;
            else if (!record.loaded)
                ++unloaded;
        }
        const plan = snapshot.adaptivePolicy?.plan ?? {};
        return {
            active: active,
            retained: retained,
            eligible: eligible,
            unloaded: unloaded,
            used: plan.usedUnits ?? 0,
            budget: plan.budgetUnits ?? 0
        };
    }

    readonly property var stateSegments: [
        {
            label: "Active",
            value: summary.active,
            color: Theme.success
        },
        {
            label: "Retained",
            value: summary.retained,
            color: Theme.accent
        },
        {
            label: "Eligible",
            value: summary.eligible,
            color: Theme.warning
        },
        {
            label: "Unloaded",
            value: summary.unloaded,
            color: Theme.textSecondary
        }
    ].filter(segment => segment.value > 0)

    readonly property var budgetSegments: {
        const used = Math.max(0, Number(summary.used ?? 0));
        const budget = Math.max(0, Number(summary.budget ?? 0));
        return [
            {
                label: "Used",
                value: Math.min(used, budget),
                color: Theme.warning
            },
            {
                label: "Available",
                value: Math.max(0, budget - used),
                color: Theme.fillElevated
            }
        ];
    }

    function stateRank(record) {
        if (record.active)
            return 0;
        if (record.adaptiveCandidate)
            return 1;
        if (record.loaded)
            return 2;
        return 3;
    }

    function stateLabel(record) {
        if (record.active)
            return "Active";
        if (record.adaptiveCandidate)
            return "Eligible";
        if (record.loaded)
            return "Retained";
        return "Unloaded";
    }

    function refresh() {
        snapshot = LifecycleService.snapshot();
    }

    Component.onCompleted: refresh()

    Connections {
        target: LifecycleService
        function onResourcesChanged() {
            root.refresh();
        }
        function onAdaptiveEnabledChanged() {
            root.refresh();
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Design.space16

        SettingsHeader {
            title: "Lifecycle"
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space8

            Text {
                text: root.summary.active
                color: Theme.textPrimary
                font.family: Design.fontMono
                font.pixelSize: Design.typeDisplay
                font.weight: Font.DemiBold
            }

            Text {
                Layout.fillWidth: true
                text: "active resources"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
            }

            Text {
                text: root.rows.length + " total"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
            }
        }

        SegmentedBarGraph {
            Layout.fillWidth: true
            segments: root.stateSegments
            title: "Resource state"
        }

        SegmentedBarGraph {
            Layout.fillWidth: true
            segments: root.budgetSegments
            title: "Retention budget"
            valueText: root.summary.used + " / " + root.summary.budget
            showLegend: false
        }

        RowLayout {
            Layout.fillWidth: true

            Text {
                Layout.fillWidth: true
                text: root.snapshot.adaptivePolicy?.enabled ? "Adaptive retention is on" : "Adaptive retention is off"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeData
            }
        }

        ListView {
            id: resourceList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Design.space4
            model: root.rows
            boundsBehavior: Flickable.StopAtBounds

            SmoothScrollBehavior {
                target: resourceList
            }
            ScrollEdgeFeedback {
                target: resourceList
            }
            ScrollBar.vertical: MinimalScrollBar {}

            delegate: LifecycleResourceRow {
                required property var modelData
                width: resourceList.width - 8
                record: modelData
                stateLabel: root.stateLabel(modelData)
            }
        }
    }
}

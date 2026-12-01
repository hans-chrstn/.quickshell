import QtQuick
import QtQuick.Layouts
import qs.components.analytics
import qs.core
import qs.services.wallpaper

Item {
    id: root

    required property var snapshot

    readonly property var plan: snapshot.cleanupPlan ?? ({})
    readonly property var cleanup: snapshot.cleanup ?? ({})
    readonly property var segments: [
        {
            label: "Posters",
            value: snapshot.posters?.bytes ?? 0,
            color: Theme.accent
        },
        {
            label: "Optimized",
            value: snapshot.optimized?.bytes ?? 0,
            color: Theme.success
        }
    ]

    implicitHeight: snapshot.scannedAt > 0 ? 144 : 88

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Design.space8
        spacing: Design.space8

        RowLayout {
            Layout.fillWidth: true

            Text {
                Layout.fillWidth: true
                text: "Cache storage"
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                font.weight: Font.DemiBold
            }

            SettingButton {
                visible: !root.snapshot.scanning
                label: root.snapshot.scannedAt > 0 ? "Refresh" : "Measure"
                onClicked: WallpaperCacheService.scan()
            }
        }

        SegmentedBarGraph {
            Layout.fillWidth: true
            visible: root.snapshot.scannedAt > 0
            segments: root.segments
            title: "Used"
            valueText: root.formatBytes(root.snapshot.totalBytes)
        }

        Text {
            Layout.fillWidth: true
            visible: root.snapshot.scannedAt <= 0
            text: root.snapshot.scanning ? "Measuring cache…" : root.snapshot.error || "Measure cache usage when needed."
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeData
            wrapMode: Text.Wrap
        }

        Text {
            Layout.fillWidth: true
            visible: root.snapshot.scannedAt > 0
            text: (root.plan.protectedCount ?? 0) + " protected    " + root.formatBytes(root.plan.reclaimBytes) + " reclaimable"
            color: Theme.textSecondary
            font.family: Design.fontMono
            font.pixelSize: Design.typeData
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            visible: root.snapshot.scannedAt > 0 && (root.cleanup.state ?? "idle") !== "idle"
            text: root.cleanup.cleaning ? "Cleaning cache" : (root.cleanup.deletedCount ?? 0) + " deleted    " + (root.cleanup.skippedCount ?? 0) + " skipped    " + root.formatBytes(root.cleanup.reclaimedBytes) + " reclaimed"
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeData
            elide: Text.ElideRight
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: Theme.separatorQuiet
    }

    function formatBytes(value) {
        const bytes = Math.max(0, Number(value) || 0);
        if (bytes >= 1024 * 1024 * 1024)
            return (bytes / (1024 * 1024 * 1024)).toFixed(1) + "G";
        if (bytes >= 1024 * 1024)
            return (bytes / (1024 * 1024)).toFixed(0) + "M";
        if (bytes >= 1024)
            return (bytes / 1024).toFixed(0) + "K";
        return bytes + "B";
    }
}

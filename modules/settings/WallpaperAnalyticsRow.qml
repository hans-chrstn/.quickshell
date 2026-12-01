import QtQuick
import QtQuick.Layouts
import qs.components.analytics
import qs.core

Item {
    id: root

    required property string screenName
    required property var record
    required property string stateLabel

    readonly property var optimization: record.optimization ?? ({})
    readonly property bool showComparison: optimization.available

    implicitHeight: showComparison ? 184 : 128

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Design.space8
        spacing: Design.space8

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space8

            Text {
                Layout.fillWidth: true
                text: root.screenName
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                font.weight: Font.DemiBold
            }

            Text {
                text: root.stateLabel
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeData
                font.weight: Font.DemiBold
            }
        }

        Text {
            Layout.fillWidth: true
            text: root.mediaSummary()
            color: Theme.textSecondary
            font.family: Design.fontMono
            font.pixelSize: Design.typeData
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            text: root.record.path || "No wallpaper assigned"
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeData
            elide: Text.ElideMiddle
        }

        Text {
            Layout.fillWidth: true
            text: root.runtimeSummary()
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeData
            elide: Text.ElideRight
        }

        ComparisonBarGraph {
            Layout.fillWidth: true
            visible: root.showComparison
            metrics: root.comparisonMetrics()
        }

        Text {
            Layout.fillWidth: true
            visible: !root.showComparison && root.optimization.applied
            text: root.optimization.mappingKnown ? "Optimized metadata is unavailable" : "Original mapping unavailable after restart"
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeData
            elide: Text.ElideRight
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 1
        color: Theme.separatorQuiet
    }

    function mediaSummary() {
        const media = record.media ?? ({});
        const geometry = media.width > 0 && media.height > 0 ? media.width + "×" + media.height : "size unknown";
        const fps = media.frameRate > 0 ? " / " + Number(media.frameRate).toFixed(0) + " fps" : "";
        const codec = media.codec ? " / " + String(media.codec).toUpperCase() : "";
        return geometry + fps + codec;
    }

    function runtimeSummary() {
        if (record.error)
            return record.error;
        if (record.kind === "static")
            return record.monitorPowered ? "Image displayed" : "Monitor off";
        let decoder = record.decoderEvicted ? "Decoder evicted" : record.decoderLoaded ? "Decoder loaded" : "Decoder idle";
        const reason = record.suspendedReason ? " / " + record.suspendedReason : "";
        return decoder + reason + "    Active " + formatDuration(record.activeDurationMs);
    }

    function formatDuration(milliseconds) {
        const seconds = Math.max(0, Number(milliseconds) || 0) / 1000;
        if (seconds < 60)
            return seconds.toFixed(seconds < 10 ? 1 : 0) + "s";
        return Math.floor(seconds / 60) + "m " + Math.floor(seconds % 60) + "s";
    }

    function comparisonMetrics() {
        const source = optimization.sourceMedia ?? ({});
        const output = optimization.outputMedia ?? ({});
        return [
            {
                label: "Pixels",
                before: Number(source.width) * Number(source.height),
                after: Number(output.width) * Number(output.height),
                beforeText: dimensions(source),
                afterText: dimensions(output)
            },
            {
                label: "Frame rate",
                before: Number(source.frameRate) || 0,
                after: Number(output.frameRate) || 0,
                beforeText: rounded(source.frameRate) + " fps",
                afterText: rounded(output.frameRate) + " fps"
            },
            {
                label: "Bitrate",
                before: Number(source.bitRate) || 0,
                after: Number(output.bitRate) || 0,
                beforeText: megabits(source.bitRate),
                afterText: megabits(output.bitRate)
            }
        ];
    }

    function dimensions(media) {
        return Number(media.width) > 0 && Number(media.height) > 0 ? media.width + "×" + media.height : "unknown";
    }

    function rounded(value) {
        return Number(value) > 0 ? Number(value).toFixed(0) : "?";
    }

    function megabits(value) {
        return Number(value) > 0 ? (Number(value) / 1000000).toFixed(1) + "M" : "unknown";
    }
}

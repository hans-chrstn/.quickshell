import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services.config
import qs.services.wallpaper

Rectangle {
    id: root

    required property var assessment
    readonly property int severity: Number(assessment?.severity) || 0
    readonly property var issues: assessment?.issues || []
    readonly property var optimization: WallpaperOptimizationService.recordFor(assessment?.path || "")
    readonly property bool optimizedCopyAvailable: WallpaperOptimizationService.currentCopyAvailable(assessment?.target || "", assessment?.path || "")
    readonly property bool optimizedCopyApplied: WallpaperOptimizationService.currentCopyApplied(assessment?.target || "", assessment?.path || "")

    implicitHeight: content.implicitHeight + Design.space20
    radius: Design.radiusGrouped
    color: Theme.fillSubtle
    border.width: 1
    border.color: severity >= 2 ? Theme.danger : severity === 1 ? Theme.warning : Theme.separator

    ColumnLayout {
        id: content
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        spacing: 3

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: String(root.assessment?.target || "Wallpaper")
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                font.weight: Font.DemiBold
            }

            Item {
                Layout.fillWidth: true
            }

            Text {
                visible: root.assessment?.state === "ready"
                text: root.severity >= 2 ? "High demand" : root.severity === 1 ? "Medium demand" : "Low demand"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeLabel
                font.weight: Font.DemiBold
            }
        }

        ProgressGlyph {
            visible: ["unknown", "queued", "probing"].indexOf(root.assessment?.state) >= 0
            running: visible
            Layout.preferredWidth: Design.space24
            Layout.preferredHeight: Design.space24
            accessibleName: "Inspecting media metadata"
        }

        Text {
            Layout.fillWidth: true
            visible: ["unknown", "queued", "probing"].indexOf(root.assessment?.state) < 0
            text: {
                const value = root.assessment || ({});
                if (value.state !== "ready")
                    return "Media metadata is unavailable";
                if (value.kind !== "video")
                    return "Static media · no decoder cost";
                const rate = value.frameRate > 0 ? " · " + value.frameRate.toFixed(1) + " FPS" : "";
                const bitrate = value.bitRate > 0 ? " · " + (value.bitRate / 1000000).toFixed(1) + " Mbps" : "";
                return value.width + "×" + value.height + rate + bitrate + (value.codec ? " · " + value.codec.toUpperCase() : "");
            }
            color: Theme.textSecondary
            font.family: Design.fontMono
            font.pixelSize: Design.typeLabel
            elide: Text.ElideRight
        }

        Repeater {
            model: root.issues

            Text {
                required property string modelData
                Layout.fillWidth: true
                text: "• " + modelData
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeLabel
                wrapMode: Text.Wrap
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.assessment?.kind === "video"

            ProgressGlyph {
                visible: ["optimizing", "preparing", "checking", "inspecting"].indexOf(root.optimization?.state) >= 0
                running: visible
                Layout.preferredWidth: Design.space24
                Layout.preferredHeight: Design.space24
                accessibleName: root.optimization?.state === "optimizing" ? "Optimizing wallpaper" : "Checking optimized copy"
            }

            Text {
                Layout.fillWidth: true
                visible: ["optimizing", "preparing", "checking", "inspecting"].indexOf(root.optimization?.state) < 0
                text: {
                    const state = String(root.optimization?.state || "idle");
                    if (WallpaperOptimizationPolicyService.isOptimizedPath(root.assessment?.path || ""))
                        return "Using a performance-optimized cache copy";
                    if (!ConfigService.allowWallpaperOptimization)
                        return "Optimization is disabled in Wallpaper Options";
                    if (root.optimizedCopyApplied)
                        return "Optimized copy applied";
                    if (root.optimizedCopyAvailable)
                        return "Optimized copy available";
                    if (state === "failed" || state === "cancelled")
                        return String(root.optimization?.error || "Optimization failed");
                    return WallpaperOptimizationPolicyService.recipeDescription(String(root.assessment?.target || ""), String(root.assessment?.path || ""));
                }
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeLabel
                wrapMode: Text.Wrap
            }

            SettingButton {
                visible: !WallpaperOptimizationService.busy && ConfigService.allowWallpaperOptimization && !root.optimizedCopyApplied && !WallpaperOptimizationPolicyService.isOptimizedPath(root.assessment?.path || "")
                label: root.optimizedCopyAvailable ? "Use Optimized" : "Optimize & Use"
                onClicked: WallpaperOptimizationService.request(String(root.assessment?.target || ""), String(root.assessment?.path || ""))
            }

            SettingButton {
                visible: WallpaperOptimizationService.busy && WallpaperOptimizationService.activeSource === String(root.assessment?.path || "")
                label: "Cancel"
                onClicked: WallpaperOptimizationService.cancel()
            }
        }
    }
}

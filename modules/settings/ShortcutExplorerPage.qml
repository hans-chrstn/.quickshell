import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.components.scrolling
import qs.core
import "../../services/shortcuts"
import "../../services/shortcuts/ShortcutModel.js" as ShortcutModel
import "../../services/launcher/LauncherIndex.js" as LauncherIndex

SettingPage {
    id: root

    property string query: ""
    readonly property var results: query.trim() ? ShortcutModel.search(ShortcutExplorerService.items, query, LauncherIndex.fuzzyScore, 256) : ShortcutExplorerService.items

    Component.onCompleted: ShortcutExplorerService.setSettingsConsumer(true)
    Component.onDestruction: ShortcutExplorerService.setSettingsConsumer(false)

    ColumnLayout {
        anchors.fill: parent
        spacing: Design.space12

        SettingsHeader {
            title: "Shortcuts"
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space8

            SettingTextField {
                Layout.fillWidth: true
                title: "Find"
                placeholder: "Key or action"
                onEdited: value => root.query = value
            }

            SettingButton {
                label: "Refresh"
                enabled: !ShortcutExplorerService.loading
                onClicked: ShortcutExplorerService.refresh()
            }
        }

        RowLayout {
            Layout.fillWidth: true

            IslandGlyph {
                visible: ShortcutExplorerService.loading
                Layout.preferredWidth: 16
                Layout.preferredHeight: 16
                name: "refresh"
                glyphColor: Theme.textSecondary
                Accessible.name: "Refreshing shortcuts"

                RotationAnimation on rotation {
                    running: ShortcutExplorerService.loading && !Design.reducedMotion
                    from: 0
                    to: 360
                    loops: Animation.Infinite
                    duration: Design.progressSpinDuration
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.results.length + " shortcuts"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeLabel
            }

            Text {
                visible: ShortcutExplorerService.conflictCount > 0
                text: ShortcutExplorerService.conflictCount + " overlaps"
                color: Theme.warning
                font.family: Design.fontText
                font.pixelSize: Design.typeLabel
            }
        }

        Text {
            Layout.fillWidth: true
            visible: ShortcutExplorerService.error.length > 0
            text: ShortcutExplorerService.error
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeBody
        }

        ListView {
            id: shortcutList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Design.space4
            model: root.results
            boundsBehavior: Flickable.StopAtBounds
            keyNavigationEnabled: true
            activeFocusOnTab: true
            ScrollBar.vertical: MinimalScrollBar {}

            delegate: HighlightableSurface {
                id: row
                required property var modelData
                required property int index

                width: Math.max(0, ListView.view.width - Design.space8)
                height: 52
                selected: ListView.isCurrentItem
                focused: activeFocus
                baseColor: "transparent"
                cornerRadius: Design.radiusControl
                accessibleName: modelData.title + ", " + (modelData.sequence || "key unavailable")
                onSurfaceActivated: shortcutList.currentIndex = index

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Design.space8
                    anchors.rightMargin: Design.space12
                    spacing: Design.space8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Design.space4

                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.title
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.conflict ? "Overlaps another shortcut" : row.modelData.submap ? row.modelData.submap : row.modelData.kind === "global" ? "Registered action" : ""
                            color: row.modelData.conflict ? Theme.warning : Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeCaption
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        text: row.modelData.sequence || "—"
                        color: row.modelData.sequence ? Theme.textPrimary : Theme.textSecondary
                        font.family: Design.fontMono
                        font.pixelSize: Design.typeLabel
                    }
                }
            }
        }
    }
}

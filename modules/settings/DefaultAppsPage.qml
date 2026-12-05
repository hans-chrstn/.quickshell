import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.components.input
import qs.components.menus
import qs.components.scrolling
import qs.core
import qs.services.defaultapps

SettingPage {
    id: root

    property string choosingType: ""

    function openChoices(type, sourceItem) {
        const record = DefaultAppsService.records.find(row => row.id === type);
        if (!record || record.apps.length === 0)
            return false;
        choosingType = type;
        appMenu.actions = record.apps.map(app => ({
                    id: app.id,
                    label: app.name,
                    selected: app.id === record.defaultId
                }));
        appMenu.preferredIndex = record.apps.findIndex(app => app.id === record.defaultId);
        return appMenu.openFor(sourceItem, sourceItem.width, sourceItem.height / 2);
    }
    Component.onCompleted: DefaultAppsService.acquire()
    Component.onDestruction: DefaultAppsService.release()

    ColumnLayout {
        anchors.fill: parent
        spacing: Design.space12

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space8
            SettingsHeader {
                Layout.fillWidth: true
                title: "Default Apps"
            }
            GlyphButton {
                glyph: "refresh"
                accessibleName: "Refresh available app defaults"
                enabled: !DefaultAppsService.busy
                onActivated: DefaultAppsService.refresh()
            }
        }

        DecoratedTextField {
            id: searchField
            Layout.fillWidth: true
            Layout.preferredHeight: 42
            leadingGlyph: "search"
            placeholderText: "Find a file type or app"
            text: DefaultAppsService.query
            onTextChanged: DefaultAppsService.query = text
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Design.space8
            Text {
                Layout.fillWidth: true
                text: DefaultAppsService.error || (DefaultAppsService.records.length + " available types")
                color: DefaultAppsService.error ? Theme.textPrimary : Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeData
            }
            IslandGlyph {
                visible: DefaultAppsService.busy
                name: "refresh"
                width: 17
                height: 17
                Accessible.name: "Updating application defaults"
                RotationAnimation on rotation {
                    running: DefaultAppsService.busy && !Design.reducedMotion
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: Design.progressSpinDuration
                }
            }
        }

        ListView {
            id: typeList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: DefaultAppsService.visibleRows
            spacing: Design.space4
            reuseItems: true
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: MinimalScrollBar {}
            SmoothScrollBehavior {
                target: typeList
            }

            delegate: HighlightableSurface {
                id: row
                required property var modelData
                readonly property var currentApp: modelData.apps.find(app => app.id === modelData.defaultId)
                width: typeList.width - Design.space8
                height: 58
                enabled: !DefaultAppsService.busy
                accessibleName: modelData.name + ", " + (currentApp?.name || "No default")
                onSurfaceActivated: {
                    root.openChoices(modelData.id, row);
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Design.space12
                    anchors.rightMargin: Design.space8
                    spacing: Design.space8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.name
                            elide: Text.ElideRight
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            font.weight: Font.DemiBold
                        }
                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.id
                            elide: Text.ElideRight
                            color: Theme.textTertiary
                            font.family: Design.fontMono
                            font.pixelSize: Design.typeLabel
                        }
                    }

                    Text {
                        Layout.preferredWidth: Math.min(160, row.width * 0.29)
                        text: row.currentApp?.name || "Choose app"
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignRight
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeData
                    }

                    IslandGlyph {
                        name: "chevronRight"
                        Layout.preferredWidth: 17
                        Layout.preferredHeight: 17
                    }
                }
            }
        }
    }

    ContextMenu {
        id: appMenu
        maxHeight: 380
        onActionTriggered: appId => DefaultAppsService.setDefault(root.choosingType, appId)
    }
}

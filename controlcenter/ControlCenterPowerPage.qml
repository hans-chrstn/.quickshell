import QtQuick
import QtQuick.Layouts
import qs.components
import qs.core
import qs.services.controlcenter
import qs.services.session

FocusScope {
    id: root

    focus: true

    Keys.onEscapePressed: event => {
        if (PowerService.pendingActionId)
            PowerService.cancel();
        else
            ControlCenterService.close();
        event.accepted = true;
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Design.space20
        spacing: Design.space8

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 40

            Text {
                Layout.fillWidth: true
                text: "Power"
                color: Theme.textPrimary
                font.family: Design.fontDisplay
                font.pixelSize: Design.typeDisplay
                font.weight: Font.DemiBold
            }

            GlyphButton {
                glyph: "close"
                accessibleName: "Close Power"
                onActivated: ControlCenterService.close()
            }
        }

        Repeater {
            model: PowerService.actions

            HighlightableSurface {
                required property var modelData
                Layout.fillWidth: true
                Layout.preferredHeight: 58
                selected: PowerService.pendingActionId === modelData.id
                selectionFillEnabled: false
                accentSelectedOutline: false
                baseColor: selected ? Theme.fillElevated : "transparent"
                cornerRadius: Design.radiusControl
                accessibleName: modelData.title
                onSurfaceActivated: PowerService.select(modelData.id)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Design.space12
                    anchors.rightMargin: Design.space12
                    spacing: Design.space12

                    IslandGlyph {
                        Layout.preferredWidth: 22
                        Layout.preferredHeight: 22
                        name: modelData.glyph
                        glyphColor: parent.parent.selected ? Theme.textPrimary : Theme.textSecondary
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Design.space2

                        Text {
                            text: modelData.title
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeDialogBody
                            font.weight: Font.Medium
                        }

                        Text {
                            text: modelData.detail
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }
                    }

                    IslandGlyph {
                        Layout.preferredWidth: 16
                        Layout.preferredHeight: 16
                        name: "chevronRight"
                        glyphColor: Theme.textTertiary
                        opacity: parent.parent.selected ? 1 : 0
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.separator
            opacity: PowerService.pendingActionId ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Design.motionStateDuration
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            spacing: Design.space8
            enabled: !!PowerService.pendingActionId
            opacity: enabled ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Design.motionControlDuration
                    easing.type: Design.motionStandardEasing
                }
            }

            Text {
                Layout.fillWidth: true
                text: PowerService.confirmationText
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            GlyphButton {
                glyph: "close"
                accessibleName: "Cancel power action"
                onActivated: PowerService.cancel()
            }

            HighlightableSurface {
                Layout.preferredWidth: 88
                Layout.preferredHeight: 38
                baseColor: Theme.tint(Theme.danger)
                outlineColor: Theme.tintBorder(Theme.danger)
                cornerRadius: Design.radiusControl
                accessibleName: "Confirm " + (PowerService.pendingActionId ? PowerService.pendingActionId : "power action")
                onSurfaceActivated: {
                    if (PowerService.confirm())
                        ControlCenterService.close();
                }

                Text {
                    anchors.centerIn: parent
                    text: PowerService.pendingTitle
                    color: Theme.danger
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    font.weight: Font.DemiBold
                }
            }
        }
    }
}

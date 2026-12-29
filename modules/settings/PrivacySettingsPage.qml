import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.core
import qs.services.config
import qs.services.privacy
import qs.services.settings

SettingPage {
    id: root

    property bool showPreview: false

    IpcHandler {
        target: "privacy-settings"

        function preview(show: bool): bool {
            root.showPreview = show;
            return root.showPreview;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Design.space16

        SettingsHeader {
            title: "Privacy"
        }

        SettingToggle {
            Layout.fillWidth: true
            title: "Activity indicator"
            description: "Show microphone, camera, and screen sharing near the island"
            checked: ConfigService.privacyIndicatorEnabled
            onToggled: value => SettingsService.setSetting("privacyIndicatorEnabled", value)
        }

        SettingButton {
            label: root.showPreview ? "Close preview" : "Preview indicators"
            onClicked: root.showPreview = !root.showPreview
        }

        Loader {
            Layout.fillWidth: true
            active: root.showPreview
            visible: active
            sourceComponent: Component {
                ColumnLayout {
                    spacing: Design.space16

                    PrivacyActivityIndicator {
                        Layout.preferredWidth: width
                        Layout.preferredHeight: height
                        previewMode: true
                    }

                    Rectangle {
                        Layout.preferredWidth: 300
                        Layout.preferredHeight: 108
                        radius: Design.radiusControl
                        color: Theme.fillSubtle
                        border.color: Theme.separator

                        Text {
                            x: Design.space12
                            y: Design.space12
                            text: "Example window"
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }

                        Rectangle {
                            x: Design.space12
                            y: 44
                            width: 166
                            height: 5
                            radius: 2
                            color: Theme.fillElevated
                        }

                        Rectangle {
                            x: Design.space12
                            y: 60
                            width: 108
                            height: 5
                            radius: 2
                            color: Theme.fillElevated
                        }

                        PrivacyWindowMarker {
                            x: parent.width - width - Design.space12
                            y: Design.space8
                            kind: "camera"
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: !root.showPreview
            text: PrivacyActivityService.active ? PrivacyActivityService.recordingActive ? "Screen recording is active" : PrivacyActivityService.screenShareActive ? "A screen is being shared" : PrivacyActivityService.cameraActive ? "A camera is active" : PrivacyActivityService.microphoneActive ? PrivacyActivityService.microphoneClients.title + " is using the microphone" : "System audio is being captured" : "No active capture"
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeBody
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }

        Item {
            Layout.fillHeight: true
        }
    }
}

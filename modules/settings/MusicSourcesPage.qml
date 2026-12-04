import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.components.scrolling
import qs.core
import qs.services.config
import qs.services.music
import qs.services.settings

SettingPage {
    id: root

    Flickable {
        id: scroll
        anchors.fill: parent
        contentWidth: width
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: MinimalScrollBar {}
        SmoothScrollBehavior {
            target: scroll
        }

        ColumnLayout {
            id: content
            width: scroll.width - Design.space8
            spacing: Design.space16

            SettingsHeader {
                title: "Music Sources"
            }

            SettingToggle {
                Layout.fillWidth: true
                title: "Navidrome"
                description: "Browse and play your server library"
                checked: ConfigService.navidromeEnabled
                onToggled: value => SettingsService.setSetting("navidromeEnabled", value)
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: ConfigService.navidromeEnabled
                spacing: Design.space12

                SettingTextField {
                    id: serverField
                    Layout.fillWidth: true
                    title: "Server URL"
                    value: ConfigService.navidromeUrl
                    placeholder: "https://music.example.com"
                    onEdited: value => SettingsService.setSetting("navidromeUrl", value.trim())
                }

                SettingTextField {
                    id: usernameField
                    Layout.fillWidth: true
                    title: "Username"
                    value: ConfigService.navidromeUsername
                    onEdited: value => SettingsService.setSetting("navidromeUsername", value.trim())
                }

                SettingTextField {
                    id: passwordField
                    Layout.fillWidth: true
                    visible: !MusicLibraryService.connected
                    title: "Password"
                    secret: true
                    placeholder: "Password"
                    onSubmitted: root.connect()
                }

                SettingToggle {
                    Layout.fillWidth: true
                    title: "Remember sign-in"
                    description: MusicSecretService.available ? "Store in the system keyring" : "Keyring unavailable in this shell"
                    checked: ConfigService.navidromeRememberPassword
                    onToggled: value => SettingsService.setSetting("navidromeRememberPassword", value)
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Design.space8

                    SettingButton {
                        label: MusicLibraryService.connected ? "Disconnect" : "Connect"
                        enabled: !MusicLibraryService.busy && !MusicSecretService.busy
                        onClicked: MusicLibraryService.connected ? MusicLibraryService.disconnect() : root.connect()
                    }

                    IslandGlyph {
                        Layout.preferredWidth: 18
                        Layout.preferredHeight: 18
                        visible: MusicLibraryService.busy
                        name: "refresh"
                        Accessible.name: MusicLibraryService.connected ? "Refreshing music library" : "Connecting to music server"

                        RotationAnimation on rotation {
                            running: MusicLibraryService.busy && !Design.reducedMotion
                            loops: Animation.Infinite
                            from: 0
                            to: 360
                            duration: Design.progressSpinDuration
                        }
                    }

                    SettingButton {
                        visible: MusicLibraryService.connected
                        label: "Refresh"
                        enabled: !MusicLibraryService.busy
                        onClicked: MusicLibraryService.refreshLibrary()
                    }

                    Item {
                        Layout.fillWidth: true
                    }
                }

                Text {
                    visible: MusicLibraryService.error.length > 0
                    Layout.fillWidth: true
                    text: MusicLibraryService.error
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    wrapMode: Text.Wrap
                }

                Text {
                    visible: MusicLibraryService.connected
                    text: MusicLibraryService.playlists.length + " playlists · " + MusicLibraryService.albums.length + " albums"
                    color: Theme.textTertiary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeLabel
                }
            }
        }
    }

    function connect() {
        SettingsService.setSetting("navidromeUrl", serverField.currentText().trim());
        SettingsService.setSetting("navidromeUsername", usernameField.currentText().trim());
        const secret = passwordField.currentText();
        passwordField.clear();
        if (!secret && ConfigService.navidromeRememberPassword)
            MusicLibraryService.restoreCredential(true);
        else
            MusicLibraryService.authorize({
                password: secret
            });
    }
}

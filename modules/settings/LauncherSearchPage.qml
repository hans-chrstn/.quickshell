import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components.scrolling
import qs.core
import qs.services.config
import qs.services.settings

SettingPage {
    id: root

    property string error: ""

    function save(key, value) {
        error = SettingsService.setSetting(key, value) ? "" : "Enter a unique prefix without spaces, or a secure search URL containing {query}.";
    }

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
                title: "Search & Commands"
            }

            SettingTextField {
                Layout.fillWidth: true
                title: "Command prefix"
                value: ConfigService.launcherCommandPrefix
                placeholder: ">"
                onEdited: value => root.save("launcherCommandPrefix", value)
            }

            SettingTextField {
                Layout.fillWidth: true
                title: "Browser search prefix"
                value: ConfigService.launcherWebPrefix
                placeholder: "?b"
                onEdited: value => root.save("launcherWebPrefix", value)
            }

            SettingTextField {
                Layout.fillWidth: true
                title: "Browser search URL"
                value: ConfigService.launcherWebSearchUrl
                placeholder: "https://example.com/search?q={query}"
                onEdited: value => root.save("launcherWebSearchUrl", value)
            }

            Text {
                Layout.fillWidth: true
                visible: root.error.length > 0
                text: root.error
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                wrapMode: Text.Wrap
            }
        }
    }
}

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Greetd
import Quickshell.Wayland
import qs.components
import qs.components.lock
import qs.core
import qs.services.session

PanelWindow {
    id: root

    readonly property string screenName: screen?.name || ""
    readonly property bool interactive: GreeterService.activeScreenName === screenName
    readonly property string previewScreenName: Quickshell.env("QS_GREETER_PREVIEW_SCREEN") || ""
    property date now: new Date()

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: Theme.wallpaperFallback
    exclusiveZone: 0
    focusable: interactive
    visible: !previewScreenName || screenName === previewScreenName
    WlrLayershell.keyboardFocus: interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onInteractiveChanged: if (interactive)
        Qt.callLater(() => passwordField.forceActiveFocus())

    Connections {
        target: GreeterService

        function onCheckingChanged() {
            if (!GreeterService.checking && root.interactive)
                Qt.callLater(() => passwordField.forceActiveFocus());
        }

        function onFailedChanged() {
            if (GreeterService.failed && !Design.reducedMotion)
                loginErrorShake.restart();
        }
    }

    Timer {
        interval: 30000
        repeat: true
        running: root.interactive
        onTriggered: root.now = new Date()
    }

    HoverHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onHoveredChanged: if (hovered)
            GreeterService.selectScreen(root.screenName)
    }

    SessionBackdrop {
        anchors.fill: parent
    }

    Column {
        visible: root.interactive
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Math.max(88, parent.height * 0.18)
        spacing: Design.space4

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "hh:mm")
            color: Theme.textPrimary
            font.family: Design.fontText
            font.pixelSize: 88
            font.weight: Font.Light
            font.letterSpacing: -3
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(root.now, "ddd d MMM")
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeBody
        }
    }

    GlassCard {
        visible: root.interactive
        width: Math.min(432, parent.width - Design.space24 * 2)
        height: content.implicitHeight + Design.space24 * 2
        anchors.centerIn: parent
        cornerRadius: Design.radiusPanel

        ColumnLayout {
            id: content
            anchors.fill: parent
            anchors.margins: Design.space24
            spacing: Design.space12

            Text {
                Layout.fillWidth: true
                text: "Sign in"
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeDisplay
                font.weight: Font.DemiBold
            }

            TextField {
                id: usernameField
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                enabled: Greetd.state === GreetdState.Inactive
                text: GreeterService.username
                placeholderText: "Username"
                color: Theme.textPrimary
                placeholderTextColor: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                background: Rectangle {
                    radius: Design.radiusControl
                    color: Theme.fillSubtle
                    border.color: usernameField.activeFocus ? Theme.focusRing : Theme.separator
                }
                onTextEdited: GreeterService.username = text
                onAccepted: passwordField.forceActiveFocus()
            }

            TextField {
                id: passwordField
                Layout.fillWidth: true
                Layout.preferredHeight: 44
                enabled: !GreeterService.checking
                placeholderText: GreeterService.requiresResponse ? GreeterService.message : "Password"
                echoMode: GreeterService.responseVisible ? TextInput.Normal : TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                color: Theme.textPrimary
                placeholderTextColor: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                background: Rectangle {
                    radius: Design.radiusControl
                    color: Theme.fillSubtle
                    border.color: GreeterService.failed ? Theme.danger : passwordField.activeFocus ? Theme.focusRing : Theme.separator
                }
                transform: Translate {
                    id: loginNudge
                }
                onAccepted: {
                    if (GreeterService.submit(usernameField.text, text))
                        text = "";
                }
            }

            AuthFailureShake {
                id: loginErrorShake
                targetItem: loginNudge
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Design.space8

                Text {
                    Layout.fillWidth: true
                    text: GreeterService.selectedSession?.name || "Session"
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                }

                GlyphButton {
                    glyph: "chevronRight"
                    rotation: sessionList.visible ? -90 : 90
                    accessibleName: "Choose session"
                    enabled: GreeterService.sessions.length > 1
                    onActivated: sessionList.visible = !sessionList.visible
                }
            }

            ColumnLayout {
                id: sessionList
                Layout.fillWidth: true
                visible: false
                spacing: Design.space4

                Repeater {
                    model: GreeterService.sessions
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        radius: Design.radiusControl
                        color: modelData.id === GreeterService.selectedSessionId ? Theme.interactionSelected : choiceHover.hovered ? Theme.interactionHover : "transparent"

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: Design.space12
                            text: modelData.name
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }

                        HoverHandler {
                            id: choiceHover
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: {
                                GreeterService.chooseSession(parent.modelData.id);
                                sessionList.visible = false;
                                passwordField.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Design.space8

                Item {
                    Layout.fillWidth: true

                    Text {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        visible: GreeterService.message.length > 0 && !GreeterService.checking
                        text: GreeterService.message
                        color: GreeterService.failed ? Theme.danger : Theme.textSecondary
                        wrapMode: Text.Wrap
                        font.family: Design.fontText
                        font.pixelSize: Design.typeData
                    }
                }

                ProgressGlyph {
                    visible: GreeterService.checking
                    running: visible
                    Layout.preferredWidth: Design.space24
                    Layout.preferredHeight: Design.space24
                    accessibleName: "Checking login"
                }

                GlyphButton {
                    visible: GreeterService.checking
                    glyph: "close"
                    accessibleName: "Cancel login check"
                    onActivated: GreeterService.cancel()
                }

                GlyphButton {
                    visible: !GreeterService.checking
                    glyph: "chevronRight"
                    accessibleName: "Sign in"
                    enabled: GreeterService.available && GreeterService.sessions.length > 0 && usernameField.text.length > 0 && passwordField.text.length > 0
                    primary: true
                    onActivated: {
                        if (GreeterService.submit(usernameField.text, passwordField.text))
                            passwordField.text = "";
                    }
                }
            }
        }
    }
}

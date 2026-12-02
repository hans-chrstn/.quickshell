import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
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
    property bool entered: false
    property bool sessionPickerOpen: false

    Timer {
        interval: 50
        running: true
        onTriggered: root.entered = true
    }

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: Theme.wallpaperFallback
    exclusiveZone: 0
    focusable: interactive
    visible: !previewScreenName || screenName === previewScreenName
    WlrLayershell.keyboardFocus: interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    onInteractiveChanged: {
        if (interactive)
            Qt.callLater(() => restoreInputFocus());
        else
            passwordField.focus = false;
    }

    function restoreInputFocus() {
        if (!interactive || GreeterService.checking)
            return;
        if (usernameField.text.trim().length === 0)
            usernameField.forceActiveFocus();
        else
            passwordField.forceActiveFocus();
    }

    Connections {
        target: GreeterService

        function onCheckingChanged() {
            if (!GreeterService.checking && root.interactive)
                Qt.callLater(() => root.restoreInputFocus());
        }

        function onFailedChanged() {
            if (GreeterService.failed) {
                Qt.callLater(() => root.restoreInputFocus());
                if (!Design.reducedMotion)
                    loginErrorShake.restart();
            }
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
        id: loginCard
        visible: root.interactive
        width: Math.min(432, parent.width - Design.space24 * 2)
        height: content.implicitHeight + Design.space24 * 2
        anchors.centerIn: parent
        cornerRadius: Design.radiusPanel
        opacity: root.entered ? 1 : 0
        scale: root.entered ? 1 : 0.96
        transform: Translate {
            y: root.entered ? 0 : Design.space20

            Behavior on y {
                enabled: !Design.reducedMotion
                SpatialSpring {
                    phase: "enter"
                }
            }
        }

        Behavior on height {
            enabled: !Design.reducedMotion
            SpatialSpring {
                phase: "morph"
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Design.motionStateDuration
                easing.type: Design.motionStandardEasing
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: Design.motionTravelDuration
                easing.type: Design.motionStandardEasing
            }
        }

        ColumnLayout {
            id: content
            anchors.fill: parent
            anchors.margins: Design.space24
            spacing: Design.space16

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
                Layout.preferredHeight: 48
                enabled: GreeterService.usernameEditable
                text: GreeterService.username
                placeholderText: "Username"
                color: Theme.textPrimary
                placeholderTextColor: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                leftPadding: Design.space4
                background: Item {
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: usernameField.activeFocus ? Theme.focusRing : Theme.separatorStrong

                        Behavior on color {
                            ColorAnimation {
                                duration: Design.motionControlDuration
                            }
                        }
                    }
                }
                onTextEdited: GreeterService.username = text
                onAccepted: passwordField.forceActiveFocus()
            }

            TextField {
                id: passwordField
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                enabled: !GreeterService.checking
                placeholderText: GreeterService.requiresResponse ? GreeterService.message : "Password"
                echoMode: GreeterService.responseVisible ? TextInput.Normal : TextInput.Password
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                color: Theme.textPrimary
                placeholderTextColor: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                leftPadding: Design.space4
                background: Item {
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: GreeterService.failed || passwordField.activeFocus ? 2 : 1
                        color: GreeterService.failed ? Theme.danger : passwordField.activeFocus ? Theme.focusRing : Theme.separatorStrong

                        Behavior on color {
                            ColorAnimation {
                                duration: Design.motionControlDuration
                            }
                        }
                    }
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

            InteractionFrame {
                Layout.fillWidth: true
                Layout.preferredHeight: 54
                baseColor: "transparent"
                activationEnabled: !GreeterService.checking && !GreeterService.requiresResponse
                onTriggered: root.sessionPickerOpen = !root.sessionPickerOpen
                Accessible.name: "Choose session, current: " + (GreeterService.selectedSession?.name || "Custom command")

                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: Design.space4
                    anchors.right: sessionChevron.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Design.space4

                    Text {
                        width: parent.width
                        text: GreeterService.selectedSession?.name || "Custom command"
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    Text {
                        width: parent.width
                        visible: GreeterService.selectedSessionId !== "custom" && GreeterService.selectedCommandPreview.length > 0 && GreeterService.selectedCommandPreview !== GreeterService.selectedSession?.name
                        text: GreeterService.selectedCommandPreview
                        color: Theme.textSecondary
                        font.family: Design.fontMono
                        font.pixelSize: Design.typeData
                        elide: Text.ElideMiddle
                    }
                }

                IslandGlyph {
                    id: sessionChevron
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 17
                    height: 17
                    name: "chevronRight"
                    rotation: root.sessionPickerOpen ? -90 : 90
                    glyphColor: Theme.textSecondary

                    Behavior on rotation {
                        NumberAnimation {
                            duration: Design.motionControlDuration
                            easing.type: Design.motionStandardEasing
                        }
                    }
                }
            }

            Item {
                id: sessionListReveal
                Layout.fillWidth: true
                property real revealExtent: root.sessionPickerOpen ? (GreeterService.sessions.length + 1) * 48 : 0
                Layout.preferredHeight: revealExtent
                visible: revealExtent > 0.5
                clip: true

                Behavior on revealExtent {
                    enabled: !Design.reducedMotion
                    SpatialSpring {
                        phase: "morph"
                    }
                }

                Column {
                    width: parent.width
                    opacity: root.sessionPickerOpen ? 1 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Design.motionStateDuration
                            easing.type: Design.motionStandardEasing
                        }
                    }

                    Repeater {
                        model: GreeterService.sessions

                        InteractionFrame {
                            required property var modelData
                            width: sessionListReveal.width
                            height: 48
                            selected: modelData.id === GreeterService.selectedSessionId
                            baseColor: "transparent"
                            onTriggered: {
                                GreeterService.chooseSession(modelData.id);
                                root.sessionPickerOpen = false;
                                passwordField.forceActiveFocus();
                            }
                            Accessible.name: "Use " + modelData.name + " session"

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: Design.space12
                                text: modelData.name
                                color: Theme.textPrimary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeBody
                            }
                        }
                    }

                    InteractionFrame {
                        width: sessionListReveal.width
                        height: 48
                        selected: GreeterService.selectedSessionId === "custom"
                        baseColor: "transparent"
                        onTriggered: {
                            GreeterService.chooseSession("custom");
                            root.sessionPickerOpen = false;
                            commandField.forceActiveFocus();
                        }
                        Accessible.name: "Use custom session command"

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: Design.space12
                            text: "Custom command"
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }
                    }
                }
            }

            Item {
                id: customCommandReveal
                property real revealExtent: GreeterService.selectedSessionId === "custom" ? GreeterService.customCommandText.length > 0 && GreeterService.customCommandResult.error ? 72 : 52 : 0
                Layout.fillWidth: true
                Layout.preferredHeight: revealExtent
                visible: revealExtent > 0.5
                clip: true

                Behavior on revealExtent {
                    enabled: !Design.reducedMotion
                    SpatialSpring {
                        phase: "morph"
                    }
                }

                TextField {
                    id: commandField
                    width: parent.width
                    height: 48
                    enabled: GreeterService.selectedSessionId === "custom" && !GreeterService.checking && !GreeterService.requiresResponse
                    text: GreeterService.customCommandText
                    maximumLength: 2048
                    placeholderText: "Command and arguments"
                    color: Theme.textPrimary
                    placeholderTextColor: Theme.textSecondary
                    font.family: Design.fontMono
                    font.pixelSize: Design.typeData
                    leftPadding: Design.space4
                    background: Item {
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 1
                            color: commandField.activeFocus ? Theme.focusRing : Theme.separatorStrong

                            Behavior on color {
                                ColorAnimation {
                                    duration: Design.motionControlDuration
                                }
                            }
                        }
                    }
                    onTextEdited: GreeterService.setCustomCommand(text)
                    onAccepted: passwordField.forceActiveFocus()
                }

                Text {
                    visible: GreeterService.customCommandText.length > 0 && GreeterService.customCommandResult.error.length > 0
                    anchors.left: parent.left
                    anchors.right: parent.right
                    y: 52
                    text: GreeterService.customCommandResult.error
                    color: Theme.danger
                    font.family: Design.fontText
                    font.pixelSize: Design.typeData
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
                    enabled: GreeterService.available && GreeterService.selectedSession !== null && usernameField.text.length > 0 && passwordField.text.length > 0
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

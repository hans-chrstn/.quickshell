import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.components
import qs.components.scrolling
import qs.core
import qs.island
import qs.services.bluetooth
import qs.services.media
import qs.services.network
import qs.services.notifications
import qs.services.power
import qs.services.time
import qs.services.wallpaper
import "../../services/session/LockPresentation.js" as LockPresentation
import "../../services/notifications/NotificationHistory.js" as NotificationHistory

FocusScope {
    id: root

    required property string screenName
    property bool preview: false
    property bool secure: false
    property bool busy: false
    property bool awaitingResponse: false
    property bool interactive: true
    property bool recoveryAvailable: false
    property bool recoveryConfirm: false
    property string authMessage: ""
    property bool authFailed: false
    property bool passwordRevealed: false
    property bool previewPasswordShown: false
    property bool previewNotificationsExpanded: false
    property int previewNotificationIndex: 0
    property string expandedLockGroupKey: ""
    readonly property bool inputRevealed: passwordRevealed || previewPasswordShown
    readonly property string wallpaperPath: WallpaperAssignmentService.wallpaperForLockScreen(screenName)
    readonly property var safeGroups: {
        const history = NotificationService.history;
        return LockPresentation.groups(NotificationHistory.lockSafe(history), NotificationHistory.maximumEntries, NotificationHistory.maximumEntries);
    }
    readonly property string visibleExpandedLockGroupKey: previewNotificationsExpanded && safeGroups.length > 0 ? safeGroups[0].key : expandedLockGroupKey
    readonly property var lockRows: LockPresentation.rows(safeGroups, visibleExpandedLockGroupKey)

    signal submitRequested(string password)
    signal cancelRequested
    signal signOutRequested
    signal screenActivated(string screenName)
    signal closeRequested

    focus: interactive

    onInteractiveChanged: {
        if (interactive)
            Qt.callLater(() => restoreInputFocus());
        else
            passwordField.focus = false;
    }

    onPreviewNotificationIndexChanged: if (preview && previewNotificationIndex < lockRows.length)
        Qt.callLater(() => notificationList.positionViewAtIndex(previewNotificationIndex, ListView.Beginning))

    HoverHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onHoveredChanged: if (hovered && !root.preview)
            root.screenActivated(root.screenName)
    }

    onBusyChanged: if (!busy && inputRevealed && interactive)
        Qt.callLater(() => restoreInputFocus())

    onAuthFailedChanged: {
        if (!authFailed)
            return;
        passwordRevealed = true;
        passwordField.text = "";
        Qt.callLater(() => restoreInputFocus());
        if (!Design.reducedMotion)
            errorShake.restart();
    }

    function restoreInputFocus() {
        if (!interactive)
            return;
        if (inputRevealed)
            passwordField.forceActiveFocus();
        else
            forceActiveFocus();
    }

    function revealPassword() {
        passwordRevealed = true;
        passwordField.forceActiveFocus();
    }

    function notificationViewportHeight() {
        const first = lockRows.slice(0, 6);
        if (first.length === 0)
            return 0;
        return first.reduce((height, row) => height + (row.kind === "header" ? 44 : Design.notificationRowHeight + (row.kind === "group" && (row.group.count > 1 || row.group.items.length > 1) ? Design.space12 : 0)), 0) + (first.length - 1) * Design.space12;
    }

    Keys.onPressed: event => {
        if (root.preview && event.key === Qt.Key_Escape) {
            root.closeRequested();
            event.accepted = true;
            return;
        }
        if (event.text && event.text.length > 0 && !event.text.match(/[\x00-\x1f]/)) {
            root.revealPassword();
            passwordField.text += event.text;
            event.accepted = true;
        }
    }

    SessionBackdrop {
        anchors.fill: parent
    }

    Image {
        anchors.fill: parent
        source: root.wallpaperPath ? "file://" + root.wallpaperPath : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        visible: status === Image.Ready
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.envelopeOpaque, 0.4)
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.max(280, parent.height * 0.38)
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "transparent"
            }
            GradientStop {
                position: 1
                color: Theme.alpha(Theme.envelopeOpaque, 0.62)
            }
        }
    }

    Item {
        id: systemStatus
        visible: root.interactive
        width: statusRow.implicitWidth + Design.space24
        height: 44
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: Design.space20
        anchors.rightMargin: Design.space20

        RowLayout {
            id: statusRow
            anchors.centerIn: parent
            spacing: Design.space12

            IslandGlyph {
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18
                visible: NetworkService.wiredLinks.length > 0
                name: "ethernet"
                glyphColor: Theme.textPrimary
                Accessible.name: "Ethernet connected"
            }

            IslandGlyph {
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18
                visible: BluetoothService.enabled
                name: "bluetooth"
                glyphColor: Theme.textPrimary
                Accessible.name: "Bluetooth on"
            }

            Item {
                Layout.preferredWidth: 28
                Layout.preferredHeight: 16
                visible: PowerStateService.available
                Accessible.name: "Battery " + Math.round(PowerStateService.percentage * 100) + " percent"

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    width: 24
                    height: 16
                    radius: Design.space4
                    color: "transparent"
                    border.width: 1.4
                    border.color: Theme.textPrimary
                }

                Rectangle {
                    x: 3
                    y: 3
                    width: 18 * Math.max(0, Math.min(1, PowerStateService.percentage))
                    height: 10
                    radius: 2
                    color: PowerStateService.percentage < 0.15 ? Theme.warning : Theme.textPrimary

                    Behavior on width {
                        enabled: !Design.reducedMotion
                        NumberAnimation {
                            duration: Design.motionControlDuration
                            easing.type: Design.motionStandardEasing
                        }
                    }
                }

                Rectangle {
                    x: 25
                    y: 5
                    width: 3
                    height: 6
                    radius: 1
                    color: Theme.textPrimary
                }
            }
        }
    }

    Column {
        visible: root.interactive
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Math.max(120, parent.height * 0.2)
        spacing: Design.space4

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(ClockService.now, "hh:mm")
            color: Theme.textPrimary
            font.family: Design.fontText
            font.pixelSize: 88
            font.weight: Font.Light
            font.letterSpacing: -3
            font.bold: false
            font.features: {
                "tnum": 1
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(ClockService.now, "ddd d MMM")
            color: Theme.textPrimary
            font.family: Design.fontText
            font.pixelSize: Design.typeBody
        }
    }

    Item {
        id: lockNotifications
        visible: root.interactive && root.lockRows.length > 0
        width: Math.min(Design.lockNotificationWidth, parent.width - Design.space24 * 2)
        height: Math.max(0, Math.min(Design.lockNotificationMaxHeight, bottomControls.y - y - Design.space16, root.notificationViewportHeight()))
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(340, parent.height * 0.37)
        clip: true

        Behavior on height {
            enabled: !Design.reducedMotion
            SpatialSpring {
                phase: "morph"
            }
        }

        ListView {
            id: notificationList
            anchors.fill: parent
            model: root.interactive ? root.lockRows : []
            spacing: Design.space12
            boundsBehavior: Flickable.StopAtBounds
            reuseItems: true
            cacheBuffer: Math.max(0, height)
            clip: true
            ScrollBar.vertical: MinimalScrollBar {}

            add: Transition {
                NumberAnimation {
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Design.motionStateDuration
                    easing.type: Design.motionStandardEasing
                }
            }

            displaced: Transition {
                NumberAnimation {
                    property: "y"
                    duration: Design.motionTravelDuration
                    easing.type: Design.motionSpatialEasing
                }
            }

            delegate: Item {
                id: noticeRow
                required property var modelData
                required property int index
                width: notificationList.width - Design.space8
                height: modelData.kind === "header" ? 44 : Design.notificationRowHeight + (modelData.kind === "group" && (modelData.group.count > 1 || modelData.group.items.length > 1) ? Design.space12 : 0)

                Loader {
                    anchors.fill: parent
                    sourceComponent: noticeRow.modelData.kind === "header" ? headerRow : noticeRow.modelData.kind === "notice" ? singleNoticeRow : groupedNoticeRow
                }

                Component {
                    id: groupedNoticeRow
                    NotificationHistoryRow {
                        group: noticeRow.modelData.group
                        lockSurface: true
                        onGroupRequested: key => {
                            const wasExpanded = root.visibleExpandedLockGroupKey === key;
                            root.previewNotificationsExpanded = false;
                            root.expandedLockGroupKey = wasExpanded ? "" : key;
                            Qt.callLater(() => root.restoreInputFocus());
                        }
                    }
                }

                Component {
                    id: headerRow
                    Item {
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: Design.space8
                            anchors.right: collapseGroup.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: noticeRow.modelData.group.source
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        GlyphButton {
                            id: collapseGroup
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            glyph: "chevronLeft"
                            accessibleName: "Collapse " + noticeRow.modelData.group.source + " notifications"
                            onActivated: {
                                root.previewNotificationsExpanded = false;
                                root.expandedLockGroupKey = "";
                                Qt.callLater(() => root.restoreInputFocus());
                            }
                        }
                    }
                }

                Component {
                    id: singleNoticeRow
                    NotificationCard {
                        notice: noticeRow.modelData.notice
                        lockSurface: true
                        showSourceOnLock: false
                        interactive: false
                    }
                }
            }
        }
    }

    Column {
        id: bottomControls
        visible: root.interactive
        width: Math.min(Design.lockDockWidth, parent.width - Design.space24 * 2)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Design.space24
        spacing: Design.space8

        Item {
            visible: PlayerService.activePlayer !== null && PlayerService.playing
            width: parent.width
            height: Design.lockMediaHeight

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: Design.space12
                anchors.rightMargin: Design.space12
                spacing: Design.space8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Design.space12

                    MediaArtwork {
                        sourceUrl: PlayerService.activePlayer?.trackArtUrl || ""
                        visible: sourceUrl.length > 0
                        Layout.preferredWidth: 52
                        Layout.preferredHeight: 52
                        cornerRadius: Design.radiusControl
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Design.space4

                        Text {
                            Layout.fillWidth: true
                            text: PlayerService.activePlayer?.trackTitle || "Playing"
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            text: PlayerService.activePlayer?.trackArtist || PlayerService.activePlayer?.identity || ""
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeData
                            elide: Text.ElideRight
                        }
                    }

                    GlyphButton {
                        glyph: "skipPrevious"
                        accessibleName: "Previous track"
                        enabled: PlayerService.activePlayer?.canGoPrevious ?? false
                        onActivated: PlayerService.previous()
                    }
                    GlyphButton {
                        glyph: PlayerService.playing ? "pause" : "play"
                        accessibleName: PlayerService.playing ? "Pause" : "Play"
                        primary: true
                        enabled: PlayerService.activePlayer?.canTogglePlaying ?? false
                        onActivated: PlayerService.togglePlaying()
                    }
                    GlyphButton {
                        glyph: "skipNext"
                        accessibleName: "Next track"
                        enabled: PlayerService.activePlayer?.canGoNext ?? false
                        onActivated: PlayerService.next()
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: Design.space4
                    radius: height / 2
                    color: Theme.alpha(Theme.textPrimary, 0.32)

                    Rectangle {
                        width: PlayerService.activePlayer?.lengthSupported && PlayerService.activePlayer.length > 0 ? parent.width * Math.max(0, Math.min(1, PlayerService.activePlayer.position / PlayerService.activePlayer.length)) : 0
                        height: parent.height
                        radius: height / 2
                        color: Theme.accent
                    }
                }
            }
        }

        Item {
            id: credentialArea
            width: parent.width
            height: root.inputRevealed ? Design.lockCredentialHeight : 40
            transform: Translate {
                id: passwordNudge
            }

            GlassCard {
                anchors.fill: parent
                visible: root.inputRevealed
                cornerRadius: Design.radiusPanel
            }

            Behavior on height {
                enabled: !Design.reducedMotion
                NumberAnimation {
                    duration: Design.motionTravelDuration
                    easing.type: Design.motionStandardEasing
                }
            }

            Text {
                anchors.centerIn: parent
                visible: !root.inputRevealed
                text: root.preview ? "Preview · Esc to close" : "Type to unlock"
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
            }

            MouseArea {
                anchors.fill: parent
                visible: !root.inputRevealed
                cursorShape: Qt.PointingHandCursor
                onClicked: root.revealPassword()
                Accessible.role: Accessible.Button
                Accessible.name: "Show password input"
            }

            TextField {
                id: passwordField
                objectName: "lockPasswordField"
                anchors.left: parent.left
                anchors.leftMargin: Design.space20
                anchors.right: root.busy ? checkProgress.left : submitPassword.left
                anchors.rightMargin: Design.space4
                anchors.verticalCenter: parent.verticalCenter
                height: Design.minimumTouchTarget
                visible: root.inputRevealed
                enabled: !root.busy
                echoMode: TextInput.Password
                passwordCharacter: "•"
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                placeholderText: root.awaitingResponse ? root.authMessage || "Response" : "Password"
                placeholderTextColor: Theme.textSecondary
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                horizontalAlignment: TextInput.AlignLeft
                background: Item {}
                onAccepted: {
                    if (root.preview || !root.secure || root.busy || text.length === 0)
                        return;
                    root.submitRequested(text);
                    text = "";
                }
            }

            GlyphButton {
                id: submitPassword
                visible: root.inputRevealed && !root.busy
                anchors.right: parent.right
                anchors.rightMargin: Design.space8
                anchors.verticalCenter: parent.verticalCenter
                glyph: "chevronRight"
                accessibleName: "Unlock"
                enabled: !root.preview && root.secure && passwordField.text.length > 0
                onActivated: {
                    root.submitRequested(passwordField.text);
                    passwordField.text = "";
                }
            }

            ProgressGlyph {
                id: checkProgress
                visible: root.inputRevealed && root.busy
                width: Design.space24
                height: Design.space24
                anchors.right: cancelCheck.left
                anchors.rightMargin: Design.space4
                anchors.verticalCenter: parent.verticalCenter
                running: visible
                accessibleName: "Checking password"
            }

            GlyphButton {
                id: cancelCheck
                visible: root.busy
                anchors.right: parent.right
                anchors.rightMargin: Design.space8
                anchors.verticalCenter: parent.verticalCenter
                glyph: "close"
                accessibleName: "Cancel password check"
                onActivated: root.cancelRequested()
            }
        }

        AuthFailureShake {
            id: errorShake
            targetItem: passwordNudge
        }

        Text {
            width: parent.width
            visible: root.authMessage.length > 0 && !root.busy
            text: root.authMessage
            color: root.authFailed ? Theme.danger : Theme.textSecondary
            horizontalAlignment: Text.AlignHCenter
            font.family: Design.fontText
            font.pixelSize: Design.typeData
            wrapMode: Text.Wrap
        }

        Item {
            visible: root.recoveryAvailable
            width: parent.width
            height: root.recoveryConfirm ? Design.lockConfirmationHeight : Design.minimumTouchTarget
            clip: true

            Behavior on height {
                enabled: !Design.reducedMotion
                SpatialSpring {
                    phase: "morph"
                }
            }

            InteractionFrame {
                width: 132
                height: Design.minimumTouchTarget
                anchors.horizontalCenter: parent.horizontalCenter
                opacity: root.recoveryConfirm ? 0 : 1
                interactive: !root.recoveryConfirm
                baseColor: "transparent"
                onTriggered: root.recoveryConfirm = true
                Accessible.name: "Sign out of the desktop"

                Text {
                    anchors.centerIn: parent
                    text: "Sign out"
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeData
                }
            }

            Column {
                width: parent.width
                y: root.recoveryConfirm ? 0 : Design.space12
                opacity: root.recoveryConfirm ? 1 : 0
                enabled: root.recoveryConfirm
                spacing: Design.space8

                Behavior on opacity {
                    NumberAnimation {
                        duration: Design.motionStateDuration
                        easing.type: Design.motionStandardEasing
                    }
                }

                Behavior on y {
                    NumberAnimation {
                        duration: Design.motionTravelDuration
                        easing.type: Design.motionStandardEasing
                    }
                }

                Text {
                    width: parent.width
                    text: "Sign out? Unsaved work will be lost."
                    color: Theme.textPrimary
                    horizontalAlignment: Text.AlignHCenter
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                }

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Design.space12

                    InteractionFrame {
                        width: 112
                        height: Design.minimumTouchTarget
                        baseColor: "transparent"
                        onTriggered: root.recoveryConfirm = false
                        Accessible.name: "Stay on lock screen"

                        Text {
                            anchors.centerIn: parent
                            text: "Stay"
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }
                    }

                    InteractionFrame {
                        width: 112
                        height: Design.minimumTouchTarget
                        baseColor: "transparent"
                        onTriggered: root.signOutRequested()
                        Accessible.name: "Confirm sign out and close the desktop session"

                        Text {
                            anchors.centerIn: parent
                            text: "Sign out"
                            color: Theme.danger
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }
                    }
                }
            }
        }
    }
}

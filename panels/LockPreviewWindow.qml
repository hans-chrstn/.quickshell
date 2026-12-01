import QtQuick
import Quickshell
import qs.components.lock
import qs.services.session

PanelWindow {
    id: root

    property var variantScreen: null
    readonly property string screenName: variantScreen?.name || ""
    screen: variantScreen

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "#101216"
    exclusiveZone: 0
    aboveWindows: true
    focusable: visible
    visible: LockController.previewOpened && LockController.previewScreenName === screenName

    LockScreenView {
        anchors.fill: parent
        screenName: root.screenName
        preview: true
        interactive: root.visible
        previewPasswordShown: LockController.previewPasswordShown
        previewNotificationsExpanded: LockController.previewNotificationsExpanded
        previewNotificationIndex: LockController.previewNotificationIndex
        busy: LockController.previewCheckingShown
        recoveryConfirm: LockController.previewRecoveryConfirm
        recoveryAvailable: true
        authFailed: LockController.previewFailureShown
        authMessage: LockController.previewFailureShown ? "Wrong password. Try again." : ""
        onCloseRequested: LockController.closePreview()
        onCancelRequested: LockController.showPreviewChecking(false)
    }
}

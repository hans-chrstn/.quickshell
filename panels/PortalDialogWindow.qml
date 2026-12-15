import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.components.filepicker
import qs.components.input
import qs.components.scrolling
import qs.core
import qs.modules.settings
import qs.services.portal
import qs.services.settings

PanelWindow {
    id: root

    required property var variantScreen
    readonly property string screenName: variantScreen?.name || ""
    readonly property var request: PortalDialogService.request || ({})
    readonly property string kind: String(request.kind || "")
    property bool choosingPrintPath: false

    screen: variantScreen
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    color: "transparent"
    exclusiveZone: 0
    aboveWindows: true
    focusable: visible && !PortalDialogService.closing
    visible: PortalDialogService.active && PortalDialogService.targetScreenName === screenName
    onVisibleChanged: {
        frame.morphReady = false;
        if (visible) {
            Qt.callLater(() => frame.entered = true);
            morphReadyTimer.restart();
        } else {
            frame.entered = false;
            morphReadyTimer.stop();
        }
        choosingPrintPath = false;
    }
    Component.onCompleted: {
        if (visible) {
            Qt.callLater(() => frame.entered = true);
            morphReadyTimer.restart();
        }
    }

    Timer {
        id: morphReadyTimer
        interval: 350
        onTriggered: frame.morphReady = true
    }

    BackgroundEffect.blurRegion: Region {
        Region {
            item: blurParkingTarget
        }
        Region {
            item: root.visible && SettingsService.enableBlur ? portalGlass : null
            topLeftRadius: portalGlass.cornerRadius
            topRightRadius: portalGlass.cornerRadius
            bottomLeftRadius: portalGlass.cornerRadius
            bottomRightRadius: portalGlass.cornerRadius
        }
    }

    Item {
        id: blurParkingTarget
        width: 1
        height: 1
        opacity: 0
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.chooserScrim
        opacity: frame.entered && !PortalDialogService.closing ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Design.motionStateDuration
                easing.type: Design.motionStandardEasing
            }
        }
    }

    Item {
        id: frame
        property bool entered: false
        property bool morphReady: false

        focus: true
        anchors.centerIn: parent
        width: Math.min(root.kind.startsWith("print-") ? 680 : root.kind === "app-chooser" ? 600 : 540, Math.max(0, parent.width - Design.space24 * 2))
        height: Math.min(root.kind.startsWith("print-") ? root.choosingPrintPath ? 650 : root.kind === "print-submit" && PortalDialogService.printDestination === "file" ? 344 : 392 + (PortalDialogService.printDestination === "file" && root.kind === "print-prepare" ? 48 : 0) + (PortalDialogService.printPageMode === "ranges" ? 48 : 0) : root.kind === "app-chooser" ? Math.min(560, Math.max(340, 270 + (root.request.apps || []).length * 56)) : root.kind === "wallpaper" ? 570 : root.kind === "account" ? 288 : root.kind === "dynamic-launcher" ? 340 : Math.min(540, Math.max(300, 280 + (root.request.choices || []).length * 72)), Math.max(0, parent.height - Design.space24 * 2))
        scale: PortalDialogService.closing || !entered ? 0.95 : 1
        opacity: PortalDialogService.closing || !entered ? 0 : 1

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                PortalDialogService.cancel();
                event.accepted = true;
            }
        }

        Behavior on scale {
            enabled: !Design.reducedMotion
            SpatialSpring {
                phase: PortalDialogService.closing ? "exit" : "enter"
            }
        }

        Behavior on height {
            enabled: !Design.reducedMotion && frame.morphReady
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

        GlassCard {
            id: portalGlass
            anchors.fill: parent
            cornerRadius: Design.radiusPanel
            backdropAvailable: SettingsService.enableBlur

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Design.space24
                spacing: Design.space16

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Design.space12

                    Text {
                        Layout.fillWidth: true
                        text: root.kind === "app-chooser" ? "Open with" : root.kind === "wallpaper" ? "Set wallpaper" : root.kind === "account" ? "Share profile" : root.kind === "dynamic-launcher" ? "Add launcher" : root.kind.startsWith("print-") ? "Print" : root.request.title || "Permission request"
                        color: Theme.textPrimary
                        font.family: Design.fontDisplay
                        font.pixelSize: Design.typeDisplay
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    GlyphButton {
                        glyph: "close"
                        accessibleName: "Cancel portal request"
                        onActivated: PortalDialogService.cancel()
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: root.kind === "app-chooser" ? String(root.request.filename || root.request.contentType || "").length > 0 : String(root.request.appId || "").length > 0
                    text: root.kind === "app-chooser" ? root.request.filename || root.request.contentType || "" : root.request.appId || ""
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    elide: Text.ElideMiddle
                }

                Loader {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    sourceComponent: root.kind === "app-chooser" ? appChooserContent : root.kind === "access" ? accessContent : root.kind === "account" ? accountContent : root.kind === "dynamic-launcher" ? launcherContent : root.kind.startsWith("print-") ? printContent : wallpaperContent
                }

                Text {
                    Layout.fillWidth: true
                    visible: PortalDialogService.error.length > 0
                    text: PortalDialogService.error
                    color: Theme.danger
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    wrapMode: Text.Wrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: !root.choosingPrintPath
                    spacing: Design.space8

                    Item {
                        Layout.fillWidth: true
                    }

                    PickerButton {
                        label: root.kind === "access" || root.kind === "account" ? root.request.denyLabel || "Deny" : "Cancel"
                        large: true
                        onActivated: PortalDialogService.cancel()
                    }

                    PickerButton {
                        label: root.kind === "app-chooser" ? "Open" : root.kind === "wallpaper" ? "Set wallpaper" : root.kind === "account" ? "Share" : root.kind === "dynamic-launcher" ? "Add" : root.kind.startsWith("print-") ? PortalDialogService.printDestination === "file" && !PortalDialogService.printReplace ? "Choose file" : root.kind === "print-prepare" ? "Continue" : PortalDialogService.printDestination === "file" ? "Save PDF" : "Print" : root.request.grantLabel || "Allow"
                        large: true
                        primary: true
                        enabled: root.kind === "app-chooser" ? PortalDialogService.selectedAppId.length > 0 : root.kind === "dynamic-launcher" ? PortalDialogService.launcherName.trim().length > 0 : root.kind === "wallpaper" ? String(root.request.path || "").length > 0 : root.kind.startsWith("print-") ? PortalDialogService.printDestination.length > 0 : true
                        onActivated: {
                            if (root.kind === "app-chooser")
                                PortalDialogService.acceptApp();
                            else if (root.kind === "wallpaper")
                                PortalDialogService.applyWallpaper();
                            else if (root.kind === "account")
                                PortalDialogService.shareAccount();
                            else if (root.kind === "dynamic-launcher")
                                PortalDialogService.installLauncher();
                            else if (root.kind.startsWith("print-")) {
                                if (PortalDialogService.printDestination === "file" && !PortalDialogService.printReplace)
                                    root.choosingPrintPath = true;
                                else
                                    PortalDialogService.acceptPrint();
                            } else
                                PortalDialogService.grant();
                        }
                    }
                }
            }
        }
    }

    Component {
        id: appChooserContent

        ColumnLayout {
            spacing: Design.space12

            DecoratedTextField {
                Layout.fillWidth: true
                text: PortalDialogService.searchText
                placeholderText: "Find an application"
                leadingGlyph: "search"
                onTextChanged: PortalDialogService.searchText = text
            }

            ListView {
                id: apps

                readonly property var matches: (root.request.apps || []).filter(app => !PortalDialogService.searchText || String(app.name || app.id).toLowerCase().includes(PortalDialogService.searchText.toLowerCase()))

                Layout.fillWidth: true
                Layout.fillHeight: true
                model: matches
                clip: true
                spacing: Design.space4
                boundsBehavior: Flickable.StopAtBounds
                reuseItems: true
                ScrollBar.vertical: MinimalScrollBar {}

                delegate: HighlightableSurface {
                    required property var modelData

                    width: apps.width - Design.space4
                    height: 52
                    selected: PortalDialogService.selectedAppId === modelData.id
                    baseColor: "transparent"
                    cornerRadius: Design.radiusControl
                    accessibleName: "Open with " + modelData.name
                    onSurfaceActivated: PortalDialogService.selectedAppId = modelData.id

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Design.space12
                        anchors.rightMargin: Design.space12
                        spacing: Design.space12

                        AppIcon {
                            Layout.preferredWidth: 28
                            Layout.preferredHeight: 28
                            name: modelData.name || modelData.id
                            icon: modelData.icon || ""
                            iconSize: 28
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.name || modelData.id
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                visible: apps.matches.length === 0
                text: "No matching application"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
            }
        }
    }

    Component {
        id: accessContent

        Flickable {
            clip: true
            contentWidth: width
            contentHeight: accessColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: MinimalScrollBar {}

            ColumnLayout {
                id: accessColumn
                width: parent.width
                spacing: Design.space12

                Text {
                    Layout.fillWidth: true
                    visible: String(root.request.subtitle || "").length > 0
                    text: root.request.subtitle || ""
                    color: Theme.textPrimary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeDialogBody
                    font.weight: Font.Medium
                    wrapMode: Text.Wrap
                }

                Text {
                    Layout.fillWidth: true
                    visible: String(root.request.body || "").length > 0
                    text: root.request.body || ""
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    wrapMode: Text.Wrap
                }

                ColumnLayout {
                    id: choicesColumn
                    Layout.fillWidth: true
                    spacing: Design.space12

                    Repeater {
                        model: root.request.choices || []

                        ColumnLayout {
                            id: choiceRow
                            required property var modelData

                            Layout.fillWidth: true
                            spacing: Design.space8

                            Text {
                                Layout.fillWidth: true
                                text: choiceRow.modelData.label
                                color: Theme.textSecondary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeBody
                            }

                            Flow {
                                Layout.fillWidth: true
                                spacing: Design.space8

                                Repeater {
                                    model: choiceRow.modelData.items.length > 0 ? choiceRow.modelData.items : [
                                        {
                                            id: "false",
                                            label: "Off"
                                        },
                                        {
                                            id: "true",
                                            label: "On"
                                        }
                                    ]

                                    HighlightableSurface {
                                        id: choiceOption
                                        required property var modelData

                                        width: Math.max(88, labelText.implicitWidth + Design.space24 + 16)
                                        height: Design.minimumTouchTarget
                                        selected: PortalDialogService.selectedChoices[choiceRow.modelData.id] === modelData.id
                                        baseColor: selected ? Theme.fillSelected : Theme.interactionRest
                                        selectedColor: Theme.fillStrong
                                        cornerRadius: Design.radiusControl
                                        accessibleName: choiceRow.modelData.label + ": " + modelData.label
                                        onSurfaceActivated: PortalDialogService.selectedChoices = Object.assign({}, PortalDialogService.selectedChoices, {
                                            [choiceRow.modelData.id]: modelData.id
                                        })

                                        Row {
                                            anchors.centerIn: parent
                                            spacing: Design.space8

                                            Rectangle {
                                                width: 8
                                                height: 8
                                                anchors.verticalCenter: parent.verticalCenter
                                                radius: 4
                                                color: choiceOption.selected ? Theme.textPrimary : Theme.textTertiary

                                                Behavior on color {
                                                    ColorAnimation {
                                                        duration: Design.motionStateDuration
                                                        easing.type: Design.motionStandardEasing
                                                    }
                                                }
                                            }

                                            Text {
                                                id: labelText
                                                text: modelData.label
                                                color: Theme.textPrimary
                                                font.family: Design.fontText
                                                font.pixelSize: Design.typeLabel
                                                font.weight: choiceOption.selected ? Font.DemiBold : Font.Normal
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: accountContent

        Item {
            ColumnLayout {
                anchors.top: parent.top
                width: parent.width
                spacing: Design.space16

                Text {
                    Layout.fillWidth: true
                    text: root.request.reason || "This application wants to use your profile."
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    wrapMode: Text.Wrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Design.space16

                    Image {
                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 48
                        visible: String(root.request.userImage || "").length > 0
                        source: root.request.userImage || ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 96
                        sourceSize.height: 96
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Design.space4

                        Text {
                            text: root.request.userName || root.request.userId || ""
                            color: Theme.textPrimary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeDialogBody
                            font.weight: Font.DemiBold
                        }

                        Text {
                            text: root.request.userId ? "Account: " + root.request.userId : ""
                            color: Theme.textSecondary
                            font.family: Design.fontText
                            font.pixelSize: Design.typeBody
                        }
                    }
                }
            }
        }
    }

    Component {
        id: launcherContent

        Item {
            ColumnLayout {
                anchors.top: parent.top
                width: parent.width
                spacing: Design.space16

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Design.space16

                    Loader {
                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 48
                        sourceComponent: String(root.request.iconSource || "").startsWith("data:") ? launcherImage : launcherThemedIcon
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.request.launcherType === 2 ? "Add this website to your applications" : "Add this application to your launcher"
                        color: Theme.textPrimary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeDialogBody
                        wrapMode: Text.Wrap
                    }
                }

                DecoratedTextField {
                    Layout.fillWidth: true
                    text: PortalDialogService.launcherName
                    placeholderText: "Launcher name"
                    enabled: root.request.editableName !== false
                    onTextChanged: PortalDialogService.launcherName = text
                }

                Text {
                    Layout.fillWidth: true
                    visible: String(root.request.target || "").length > 0
                    text: root.request.target || ""
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    elide: Text.ElideMiddle
                }
            }
        }
    }

    Component {
        id: launcherImage

        Image {
            source: root.request.iconSource || ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            sourceSize.width: 96
            sourceSize.height: 96
        }
    }

    Component {
        id: launcherThemedIcon

        AppIcon {
            name: root.request.name || "Launcher"
            icon: root.request.iconSource || root.request.appId || ""
            iconSize: 48
        }
    }

    Component {
        id: printContent

        Loader {
            anchors.fill: parent
            sourceComponent: root.choosingPrintPath ? printFileChooser : printOptions
        }
    }

    Component {
        id: printFileChooser

        FilePicker {
            mode: "save"
            portalMode: true
            initialPath: PortalDialogService.printOutputPath.substring(0, PortalDialogService.printOutputPath.lastIndexOf("/")) || Quickshell.env("HOME") || "/"
            suggestedName: PortalDialogService.printOutputPath.substring(PortalDialogService.printOutputPath.lastIndexOf("/") + 1)
            acceptLabel: "Choose"
            fileFilters: [
                {
                    name: "PDF",
                    patterns: [
                        {
                            type: 0,
                            value: "*.pdf"
                        }
                    ]
                }
            ]
            onAccepted: paths => {
                PortalDialogService.printOutputPath = paths[0] || "";
                PortalDialogService.printReplace = true;
                root.choosingPrintPath = false;
            }
            onCanceled: root.choosingPrintPath = false
        }
    }

    Component {
        id: printOptions

        Flickable {
            clip: true
            contentWidth: width
            contentHeight: printOptionsColumn.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: MinimalScrollBar {}

            ColumnLayout {
                id: printOptionsColumn
                width: parent.width
                spacing: Design.space16

                Text {
                    Layout.fillWidth: true
                    text: root.request.title || "Document"
                    color: Theme.textPrimary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeDialogBody
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: Design.space8

                    Repeater {
                        model: (root.request.printers || []).concat(root.request.allowPdf ? ["file"] : [])

                        HighlightableSurface {
                            id: printerOption
                            required property string modelData
                            width: Math.max(120, printerLabel.implicitWidth + Design.space24 * 2)
                            height: Design.minimumTouchTarget
                            selected: PortalDialogService.printDestination === modelData
                            baseColor: selected ? Theme.fillSelected : Theme.interactionRest
                            selectedColor: Theme.fillStrong
                            cornerRadius: Design.radiusControl
                            accessibleName: modelData === "file" ? "Save as PDF" : "Print to " + modelData
                            onSurfaceActivated: PortalDialogService.printDestination = modelData

                            Text {
                                id: printerLabel
                                anchors.centerIn: parent
                                text: printerOption.modelData === "file" ? "Save PDF" : printerOption.modelData
                                color: Theme.textPrimary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeBody
                            }
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    visible: (root.request.printers || []).length === 0 && !root.request.allowPdf
                    text: "No printer is available for this document."
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                    wrapMode: Text.Wrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: PortalDialogService.printDestination === "file"
                    spacing: Design.space12

                    Text {
                        Layout.fillWidth: true
                        text: PortalDialogService.printOutputPath
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                        elide: Text.ElideMiddle
                    }

                    PickerButton {
                        label: "Choose file"
                        visible: PortalDialogService.printReplace
                        onActivated: root.choosingPrintPath = true
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: root.kind === "print-prepare" || PortalDialogService.printDestination !== "file"
                    spacing: Design.space12

                    Text {
                        text: "Copies"
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                    }

                    SettingNumericStepper {
                        Layout.preferredWidth: 160
                        value: Number(PortalDialogService.printCopies) || 1
                        from: 1
                        to: 99
                        stepSize: 1
                        accessibleName: "Copies"
                        onValueEdited: value => PortalDialogService.printCopies = String(value)
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    PickerButton {
                        label: PortalDialogService.printOrientation === "portrait" ? "Portrait" : "Landscape"
                        large: true
                        onActivated: PortalDialogService.printOrientation = PortalDialogService.printOrientation === "portrait" ? "landscape" : "portrait"
                    }

                    PickerButton {
                        label: PortalDialogService.printDuplex === "simplex" ? "One side" : PortalDialogService.printDuplex === "vertical" ? "Two sides" : "Flip short edge"
                        large: true
                        onActivated: PortalDialogService.printDuplex = PortalDialogService.printDuplex === "simplex" ? "vertical" : PortalDialogService.printDuplex === "vertical" ? "horizontal" : "simplex"
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    visible: root.kind === "print-prepare" || PortalDialogService.printDestination !== "file"
                    spacing: Design.space8

                    Repeater {
                        model: [
                            {
                                id: "all",
                                label: "All pages"
                            },
                            {
                                id: "current",
                                label: "Current",
                                available: root.request.hasCurrentPage === true
                            },
                            {
                                id: "selection",
                                label: "Selection",
                                available: root.request.hasSelectedPages === true
                            },
                            {
                                id: "ranges",
                                label: "Range"
                            }
                        ].filter(option => option.available !== false)

                        HighlightableSurface {
                            id: pageOption
                            required property var modelData
                            width: Math.max(84, pageLabel.implicitWidth + Design.space24)
                            height: Design.minimumTouchTarget
                            selected: PortalDialogService.printPageMode === modelData.id
                            baseColor: selected ? Theme.fillSelected : Theme.interactionRest
                            selectedColor: Theme.fillStrong
                            cornerRadius: Design.radiusControl
                            accessibleName: modelData.label
                            onSurfaceActivated: PortalDialogService.printPageMode = modelData.id

                            Text {
                                id: pageLabel
                                anchors.centerIn: parent
                                text: pageOption.modelData.label
                                color: Theme.textPrimary
                                font.family: Design.fontText
                                font.pixelSize: Design.typeBody
                            }
                        }
                    }
                }

                DecoratedTextField {
                    Layout.fillWidth: true
                    visible: PortalDialogService.printPageMode === "ranges" && (root.kind === "print-prepare" || PortalDialogService.printDestination !== "file")
                    text: PortalDialogService.printRanges
                    placeholderText: "Pages: 1-3,5"
                    onTextChanged: PortalDialogService.printRanges = text
                }
            }
        }
    }

    Component {
        id: wallpaperContent

        ColumnLayout {
            spacing: Design.space12

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Design.radiusGrouped
                color: Theme.surfaceGrouped
                clip: true

                Image {
                    id: wallpaperImage
                    anchors.fill: parent
                    source: root.request.path ? "file://" + encodeURI(root.request.path) : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }

                Text {
                    anchors.centerIn: parent
                    visible: wallpaperImage.status === Image.Error || !root.request.path
                    text: root.request.path ? "Preview unavailable" : "No image selected"
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeBody
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.request.target === "both" ? "Desktop and lock screen" : root.request.target === "lockscreen" ? "Lock screen" : "Desktop"
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
                font.weight: Font.Medium
            }
        }
    }
}

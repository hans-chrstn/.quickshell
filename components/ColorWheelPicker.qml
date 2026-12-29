import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.core
import "ColorWheelModel.js" as ColorModel

Item {
    id: root

    required property string value
    property bool showCodes: false
    property bool showOpacity: true
    property real opacityValue: 1
    property real maximumOpacity: 1
    property real wheelSize: Design.colorWheelDiameter
    readonly property string selectedHex: ColorModel.normalizeHex(value) || Theme.accent.toString()
    readonly property var hsv: ColorModel.hsvFromHex(selectedHex)
    readonly property var codes: ColorModel.formats(selectedHex, opacityValue)
    readonly property real radius: wheelSize / 2 - Design.space4
    signal colorEdited(string hex)
    signal opacityEdited(real value)

    implicitWidth: showCodes ? Math.max(wheelSize, Design.colorWheelCodeWidth) : wheelSize + 48 + Design.space8 + (showOpacity ? 48 + Design.space8 : 0)
    implicitHeight: wheelSize + (showCodes ? 124 : 0)
    activeFocusOnTab: true
    Accessible.name: "Color disc"

    function pick(x, y, dragging = false) {
        const dx = x - wheelSize / 2;
        const dy = y - wheelSize / 2;
        const distance = Math.hypot(dx, dy);
        if (!dragging && distance > radius + Design.space8)
            return false;
        const saturation = Math.max(0, Math.min(1, distance / radius));
        const angle = Math.atan2(dy, dx) + Math.PI / 2;
        const hue = distance < 2 ? hsv.h : ((angle / (Math.PI * 2)) % 1 + 1) % 1;
        colorEdited(ColorModel.hexFromHsv(hue, saturation, hsv.v));
        return true;
    }

    Keys.onPressed: event => {
        const step = event.modifiers & Qt.ShiftModifier ? 0.1 : 0.02;
        let hex = "";
        if (event.key === Qt.Key_Left)
            hex = ColorModel.hexFromHsv(hsv.h - step, hsv.s, hsv.v);
        else if (event.key === Qt.Key_Right)
            hex = ColorModel.hexFromHsv(hsv.h + step, hsv.s, hsv.v);
        else if (event.key === Qt.Key_Up)
            hex = ColorModel.hexFromHsv(hsv.h, hsv.s + step, hsv.v);
        else if (event.key === Qt.Key_Down)
            hex = ColorModel.hexFromHsv(hsv.h, hsv.s - step, hsv.v);
        else if (event.key === Qt.Key_PageUp)
            hex = ColorModel.hexFromHsv(hsv.h, hsv.s, hsv.v + step);
        else if (event.key === Qt.Key_PageDown)
            hex = ColorModel.hexFromHsv(hsv.h, hsv.s, hsv.v - step);
        if (hex) {
            colorEdited(hex);
            event.accepted = true;
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Design.space12

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Design.space8

            Item {
                id: wheel
                Layout.preferredWidth: root.wheelSize
                Layout.preferredHeight: root.wheelSize

                Canvas {
                    anchors.fill: parent
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        const center = root.wheelSize / 2;
                        ctx.beginPath();
                        ctx.arc(center, center, root.radius, 0, Math.PI * 2);
                        ctx.clip();
                        const step = 2;
                        for (let y = center - root.radius; y < center + root.radius; y += step) {
                            for (let x = center - root.radius; x < center + root.radius; x += step) {
                                const dx = x + step / 2 - center;
                                const dy = y + step / 2 - center;
                                const distance = Math.hypot(dx, dy);
                                if (distance > root.radius + step)
                                    continue;
                                const hue = ((Math.atan2(dy, dx) + Math.PI / 2) / (Math.PI * 2) + 1) % 1;
                                ctx.fillStyle = ColorModel.hexFromHsv(hue, Math.min(1, distance / root.radius), 1);
                                ctx.fillRect(x, y, step, step);
                            }
                        }
                    }
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: root.radius * 2
                    height: width
                    radius: width / 2
                    color: Theme.alpha(Theme.wallpaperFallback, 1 - root.hsv.v)
                }

                Rectangle {
                    x: root.wheelSize / 2 + Math.sin(root.hsv.h * Math.PI * 2) * root.hsv.s * root.radius - width / 2
                    y: root.wheelSize / 2 - Math.cos(root.hsv.h * Math.PI * 2) * root.hsv.s * root.radius - height / 2
                    width: 14
                    height: 14
                    radius: 7
                    color: root.selectedHex
                    border.color: Theme.textPrimary
                    border.width: 2
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onPressed: mouse => {
                        if (root.pick(mouse.x, mouse.y))
                            root.forceActiveFocus();
                        else
                            mouse.accepted = false;
                    }
                    onPositionChanged: mouse => {
                        if (pressed)
                            root.pick(mouse.x, mouse.y, true);
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    visible: root.activeFocus
                    radius: width / 2
                    color: "transparent"
                    border.color: Theme.focusRing
                    border.width: 1
                }
            }

            ColumnLayout {
                Layout.preferredWidth: 48
                spacing: Design.space4

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Math.round(root.hsv.v * 100) + "%"
                    color: Theme.textPrimary
                    font.family: Design.fontMono
                    font.pixelSize: Design.typeLabel
                }

                ValueSlider {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: Design.minimumTouchTarget
                    Layout.preferredHeight: 124
                    orientation: Qt.Vertical
                    from: 0
                    to: 100
                    stepSize: 1
                    value: root.hsv.v * 100
                    accentColor: Theme.accent
                    Accessible.name: "Brightness"
                    onEditRequested: value => root.colorEdited(ColorModel.hexFromHsv(root.hsv.h, root.hsv.s, value / 100))
                }

                IslandGlyph {
                    Layout.alignment: Qt.AlignHCenter
                    width: 16
                    height: 16
                    name: "sun"
                    glyphColor: Theme.textSecondary
                    Accessible.name: "Brightness"
                }
            }

            ColumnLayout {
                visible: root.showOpacity
                Layout.preferredWidth: 48
                spacing: Design.space4

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Math.round(root.opacityValue * 100) + "%"
                    color: Theme.textPrimary
                    font.family: Design.fontMono
                    font.pixelSize: Design.typeLabel
                }

                ValueSlider {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: Design.minimumTouchTarget
                    Layout.preferredHeight: 124
                    orientation: Qt.Vertical
                    from: 0
                    to: root.maximumOpacity * 100
                    stepSize: 1
                    value: root.opacityValue * 100
                    accentColor: Theme.accent
                    Accessible.name: "Opacity"
                    onEditRequested: value => root.opacityEdited(value / 100)
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Opacity"
                    color: Theme.textSecondary
                    font.family: Design.fontText
                    font.pixelSize: Design.typeCaption
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            visible: root.showCodes
            columns: 2
            columnSpacing: Design.space12
            rowSpacing: Design.space4

            Text {
                text: "Hex"
                color: Theme.textSecondary
                font.family: Design.fontText
                font.pixelSize: Design.typeBody
            }

            TextField {
                id: hexField
                Layout.fillWidth: true
                Layout.preferredHeight: Design.minimumTouchTarget
                selectByMouse: true
                color: Theme.textPrimary
                font.family: Design.fontMono
                font.pixelSize: Design.typeBody
                background: Rectangle {
                    radius: Design.radiusControl
                    color: Theme.fillSubtle
                    border.color: parent.activeFocus ? Theme.accent : Theme.separator
                }
                onAccepted: {
                    const normalized = ColorModel.normalizeHex(text);
                    if (normalized) {
                        root.colorEdited(normalized);
                        text = normalized;
                    } else {
                        text = root.selectedHex;
                    }
                }
            }

            Binding {
                target: hexField
                property: "text"
                value: root.selectedHex
                when: !hexField.activeFocus
            }

            Repeater {
                model: [
                    {
                        label: "RGB",
                        value: root.codes?.rgb || ""
                    },
                    {
                        label: "RGBA",
                        value: root.codes?.rgba || ""
                    },
                    {
                        label: "HSL",
                        value: root.codes?.hsl || ""
                    },
                    {
                        label: "HSV",
                        value: root.codes?.hsv || ""
                    }
                ]

                RowLayout {
                    required property var modelData

                    Layout.columnSpan: 2
                    Layout.fillWidth: true
                    spacing: Design.space12

                    Text {
                        Layout.preferredWidth: 36
                        text: parent.modelData.label
                        color: Theme.textSecondary
                        font.family: Design.fontText
                        font.pixelSize: Design.typeBody
                    }

                    Text {
                        Layout.fillWidth: true
                        text: parent.modelData.value
                        color: Theme.textPrimary
                        font.family: Design.fontMono
                        font.pixelSize: Design.typeBody
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}

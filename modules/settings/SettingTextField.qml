import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.core

Item {
    id: root

    required property string title
    property string value: ""
    property string placeholder: ""
    property bool secret: false
    signal edited(string value)
    signal textEdited(string value)
    signal submitted(string value)

    implicitHeight: 66

    ColumnLayout {
        anchors.fill: parent
        spacing: Design.space6

        Text {
            text: root.title
            color: Theme.textSecondary
            font.family: Design.fontText
            font.pixelSize: Design.typeLabel
        }

        TextField {
            id: field
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            text: root.value
            placeholderText: root.placeholder
            echoMode: root.secret ? TextInput.Password : TextInput.Normal
            selectByMouse: true
            font.family: Design.fontText
            font.pixelSize: Design.typeBody
            color: Theme.textPrimary
            placeholderTextColor: Theme.textTertiary
            background: Rectangle {
                radius: Design.radiusControl
                color: Theme.interactionHover
                border.color: field.activeFocus ? Theme.accent : Theme.separator
            }
            onEditingFinished: root.edited(text)
            onTextEdited: root.textEdited(text)
            onAccepted: root.submitted(text)
        }
    }

    function clear() {
        field.clear();
    }

    function currentText() {
        return field.text;
    }

    function focusInput() {
        field.forceActiveFocus();
    }
}

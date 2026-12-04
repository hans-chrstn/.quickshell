import QtQuick
import qs.core
import "../../services/audio/EasyEffectsChainModel.js" as ChainModel

Item {
    id: root

    required property var field
    property var value
    property bool editingEnabled: true
    property bool invalid: false
    signal editRequested(string propertyName, string value)

    implicitHeight: 38

    function displayedValue() {
        if (value === undefined || value === null)
            return "—";
        if (field.type === "bool")
            return value ? "On" : "Off";
        return String(value);
    }

    Text {
        anchors.left: parent.left
        anchors.right: valueField.left
        anchors.rightMargin: Design.space8
        anchors.verticalCenter: parent.verticalCenter
        text: root.field.label
        color: Theme.textSecondary
        font.family: Design.fontText
        font.pixelSize: Design.typeBody
        elide: Text.ElideRight
    }

    Rectangle {
        id: valueField

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 116
        height: 32
        radius: Design.radiusControl
        color: editor.activeFocus ? Theme.interactionSelected : hover.hovered ? Theme.interactionHover : "transparent"
        border.width: editor.activeFocus || root.invalid ? 1 : 0
        border.color: root.invalid ? Theme.danger : Theme.focusRing

        HoverHandler {
            id: hover
        }

        TapHandler {
            enabled: root.editingEnabled && root.field.type === "bool" && root.value !== undefined
            onTapped: root.editRequested(root.field.name, root.value ? "false" : "true")
        }

        TextInput {
            id: editor

            anchors.left: parent.left
            anchors.right: unitLabel.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.leftMargin: Design.space8
            anchors.rightMargin: root.field.unit.length > 0 ? Design.space4 : Design.space8
            verticalAlignment: TextInput.AlignVCenter
            horizontalAlignment: TextInput.AlignRight
            color: Theme.textPrimary
            selectionColor: Theme.selection
            selectedTextColor: Theme.envelopeOpaque
            font.family: Design.fontMono
            font.pixelSize: Design.typeBody
            enabled: root.editingEnabled && root.field.type !== "bool" && root.value !== undefined
            selectByMouse: true
            maximumLength: 16
            text: root.displayedValue()
            onActiveFocusChanged: if (activeFocus)
                selectAll()
            onTextEdited: root.invalid = false
            onAccepted: {
                if (!ChainModel.parseProperty(text, root.field.type).valid) {
                    root.invalid = true;
                    selectAll();
                    return;
                }
                root.editRequested(root.field.name, text);
                focus = false;
            }

            Accessible.name: root.field.label + " value"
        }

        Text {
            id: unitLabel

            anchors.right: parent.right
            anchors.rightMargin: Design.space8
            anchors.verticalCenter: parent.verticalCenter
            text: root.field.unit
            visible: text.length > 0
            color: Theme.textTertiary
            font.family: Design.fontText
            font.pixelSize: Design.typeCaption
        }
    }

    onValueChanged: if (!editor.activeFocus)
        editor.text = displayedValue()
}

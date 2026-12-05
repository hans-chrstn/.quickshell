import QtQuick
import QtQuick.Controls
import qs.core
import qs.components.menus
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
        if (field.type === "double") {
            const number = Number(value);
            if (!Number.isFinite(number))
                return "—";
            return String(Number(Math.abs(number) < 0.0001 && number !== 0 ? number.toPrecision(3) : number.toFixed(4)));
        }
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
        width: 148
        height: 32
        radius: Design.radiusControl
        color: editor.activeFocus || choiceButton.activeFocus ? Theme.interactionSelected : hover.hovered ? Theme.interactionHover : "transparent"
        border.width: editor.activeFocus || choiceButton.activeFocus || root.invalid ? 1 : 0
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
            visible: root.field.type !== "enum"
            enabled: root.editingEnabled && root.field.type !== "bool" && visible && root.value !== undefined
            selectByMouse: true
            maximumLength: root.field.type === "string" ? 128 : 16
            text: root.displayedValue()
            onActiveFocusChanged: {
                text = activeFocus && root.value !== undefined && root.value !== null ? String(root.value) : root.displayedValue();
                if (activeFocus)
                    selectAll();
            }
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
            anchors.left: editor.left
            anchors.right: editor.right
            anchors.verticalCenter: editor.verticalCenter
            text: "None"
            visible: root.field.type === "string" && root.value === "" && !editor.activeFocus
            color: Theme.textTertiary
            font.family: Design.fontText
            font.pixelSize: Design.typeCaption
            horizontalAlignment: Text.AlignRight
        }

        AbstractButton {
            id: choiceButton
            objectName: "effectChoice"
            anchors.fill: parent
            visible: root.field.type === "enum"
            enabled: visible && root.editingEnabled && root.value !== undefined
            focusPolicy: Qt.StrongFocus
            onClicked: choiceMenu.openFor(valueField, valueField.width, valueField.height + Design.space4)
            Accessible.name: root.field.label + " choice"
            contentItem: Text {
                leftPadding: Design.space8
                rightPadding: Design.space8
                text: root.value === undefined ? "—" : String(root.field.choices.find(choice => choice.value === root.value)?.label || root.value)
                color: Theme.textPrimary
                font.family: Design.fontText
                font.pixelSize: Design.typeCaption
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                horizontalAlignment: Text.AlignRight
            }
            background: Item {}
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

    ContextMenu {
        id: choiceMenu
        objectName: "effectChoiceMenu"
        actions: root.field.type === "enum" ? root.field.choices.map(choice => ({
                    id: String(choice.value),
                    label: choice.label
                })) : []
        preferredIndex: root.field.type === "enum" ? root.field.choices.findIndex(choice => choice.value === root.value) : -1
        maxHeight: Design.menuMaxHeight
        onActionTriggered: actionId => root.editRequested(root.field.name, actionId)
    }

    onValueChanged: if (!editor.activeFocus)
        editor.text = displayedValue()
}

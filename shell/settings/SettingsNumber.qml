import QtQuick
import QtQuick.Layouts
import qs

// Click-to-edit numeric readout paired with slider rows in SettingsRow.
Item {
    id: control

    required property var spec
    required property real value
    property string displayText: ""
    property bool editing: false
    property bool invalid: false
    signal edited(real value)

    Layout.preferredWidth: Math.max(Theme.px(76), valueLabel.implicitWidth + Theme.spacingS * 2)
    implicitHeight: Theme.px(30)

    onValueChanged: if (editing) cancelEditing()

    function cancelEditing() {
        invalid = false;
        editing = false;
        numberField.input.focus = false;
    }

    function startEditing() {
        numberField.text = String(Math.round(value * (spec.unit === "pct" ? 100 : 1) * 100) / 100);
        invalid = false;
        editing = true;
        numberField.focusInput();
        numberField.selectAll();
    }

    function commitValue(text) {
        var input = text.trim();
        var numeric = Number(input);
        if (!/^[+-]?(?:\d+(?:\.\d*)?|\.\d+)$/.test(input) || !isFinite(numeric)) {
            invalid = true;
            return false;
        }
        var value = numeric / (spec.unit === "pct" ? 100 : 1);
        var snapped = spec.min + Math.round((value - spec.min) / spec.step) * spec.step;
        edited(Math.round(Theme.clamp(snapped, spec.min, spec.max) * 100) / 100);
        invalid = false;
        editing = false;
        return true;
    }

    Button {
        anchors.fill: parent
        visible: !control.editing
        activeFocusOnTab: true
        active: activeFocus
        framed: true
        passWheel: true
        Accessible.name: qsTr("Edit %1: %2").arg(control.spec.label).arg(control.displayText)
        onClicked: control.startEditing()

        StyledText {
            id: valueLabel
            anchors.centerIn: parent
            text: control.displayText
            font.pixelSize: Theme.fontSmall
            color: Theme.textSurfaceVariant
        }
    }

    TextField {
        id: numberField
        anchors.fill: parent
        visible: control.editing
        horizontalPadding: Theme.spacingXs
        horizontalAlignment: TextInput.AlignRight
        textColor: control.invalid ? Theme.textPanelError : Theme.textSurface
        inputActiveFocusOnTab: true
        accessibleName: control.spec.unit === "items"
            ? qsTr("%1 (items)").arg(control.spec.label)
            : control.spec.unit ? qsTr("%1 (%2)").arg(control.spec.label).arg(control.spec.unit === "pct" ? "%" : control.spec.unit) : control.spec.label
        onTextEdited: control.invalid = false
        onAccepted: {
            if (control.editing && control.commitValue(text))
                control.nextItemInFocusChain().forceActiveFocus(Qt.TabFocusReason);
        }
        onFocusedChanged: {
            if (!focused && control.editing) {
                control.commitValue(text);
                control.editing = false;
            }
        }
        Keys.onEscapePressed: event => {
            control.invalid = false;
            control.editing = false;
            control.nextItemInFocusChain().forceActiveFocus(Qt.TabFocusReason);
            event.accepted = true;
        }
    }
}

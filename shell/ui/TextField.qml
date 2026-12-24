import QtQuick
import QtQuick.Layouts
import qs

// Themed text input: wraps Field, a styled TextInput, an optional placeholder,
// and optional trailing controls (e.g. search icon or password visibility toggle).
Field {
    id: field

    property alias text: textInput.text
    property alias echoMode: textInput.echoMode
    property alias passwordCharacter: textInput.passwordCharacter
    property alias horizontalAlignment: textInput.horizontalAlignment
    property alias maximumLength: textInput.maximumLength
    property alias selectByMouse: textInput.selectByMouse
    property alias textColor: textInput.color
    property alias selectionColor: textInput.selectionColor
    property alias selectedTextColor: textInput.selectedTextColor
    property alias font: textInput.font
    property alias inputFocus: textInput.focus
    property alias inputEnabled: textInput.enabled
    property alias inputActiveFocusOnTab: textInput.activeFocusOnTab
    property string placeholder: ""
    property color placeholderColor: Theme.textSurfaceVariant
    property bool placeholderItalic: true
    property real horizontalPadding: Theme.spacingS
    property alias trailing: tail.data
    property string accessibleName: ""

    signal accepted()
    signal textEdited()

    input: textInput

    function focusInput() {
        textInput.forceActiveFocus();
    }

    function selectAll() {
        textInput.selectAll();
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: field.horizontalPadding
        anchors.rightMargin: field.horizontalPadding
        spacing: Theme.spacingS

        TextInput {
            id: textInput
            Layout.fillWidth: true
            Layout.fillHeight: true
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.textSurface
            selectionColor: Theme.primary
            selectedTextColor: Theme.textPrimary
            font.family: Theme.font
            font.pixelSize: Theme.fontBody
            passwordCharacter: "\u25cf"
            clip: true
            Accessible.name: field.accessibleName
            onAccepted: field.accepted()
            onTextEdited: field.textEdited()

            StyledText {
                anchors.fill: parent
                visible: textInput.text === "" && field.placeholder !== ""
                text: field.placeholder
                color: field.placeholderColor
                font.italic: field.placeholderItalic
                font.pixelSize: textInput.font.pixelSize
                horizontalAlignment: textInput.horizontalAlignment
            }
        }

        RowLayout {
            id: tail
            visible: children.length > 0
            spacing: Theme.spacingXs
        }
    }
}

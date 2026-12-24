import QtQuick
import QtQuick.Layouts
import "Icons.js" as Icons

// Password input with a circular spinning submit button shared by lock & greeter.
RowLayout {
    id: row

    property bool busy: false
    property string placeholder: qsTr("Password")
    property alias text: field.text
    readonly property Item input: field.input

    signal submitted(string password)

    function focusInput() {
        field.focusInput();
    }

    Layout.fillWidth: true
    Layout.topMargin: Theme.spacingS
    spacing: Theme.spacingS

    TextField {
        id: field
        Layout.fillWidth: true
        prominent: true
        horizontalPadding: Theme.spacingM
        echoMode: TextInput.Password
        inputEnabled: !row.busy
        inputFocus: true
        placeholder: row.placeholder
        Component.onCompleted: focusInput()
        onAccepted: row.submitted(text)
    }

    Button {
        implicitWidth: Theme.px(34)
        implicitHeight: Theme.px(34)
        radius: Theme.radiusFull
        framed: true
        active: field.text !== ""
        onClicked: row.submitted(field.text)

        Fill {
            anchors.fill: parent
            anchors.margins: 1
            z: -1
        }

        MdIcon {
            anchors.centerIn: parent
            codepoint: row.busy ? Icons.refresh : Icons.arrowRight
            font.pixelSize: Theme.iconPx(18)
            RotationAnimation on rotation {
                running: row.busy
                from: 0
                to: 360
                duration: 900
                loops: Animation.Infinite
            }
        }
    }
}

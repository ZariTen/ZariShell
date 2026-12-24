import QtQuick
import QtQuick.Layouts
import qs

// Centered logon surface with a shake animation on authentication failure.
Item {
    id: card

    default property alias content: cardColumn.data

    function shake() {
        shakeAnim.restart();
    }

    anchors.horizontalCenter: parent.horizontalCenter
    width: Theme.widthPx(380)
    height: cardColumn.implicitHeight + Theme.spacingXl * 2

    transform: Translate { id: shakeOffset }

    SequentialAnimation {
        id: shakeAnim
        loops: 1
        NumberAnimation { target: shakeOffset; property: "x"; to: -14; duration: Theme.dur(50) }
        NumberAnimation { target: shakeOffset; property: "x"; to: 12; duration: Theme.dur(70) }
        NumberAnimation { target: shakeOffset; property: "x"; to: -8; duration: Theme.dur(60) }
        NumberAnimation { target: shakeOffset; property: "x"; to: 5; duration: Theme.dur(50) }
        NumberAnimation { target: shakeOffset; property: "x"; to: 0; duration: Theme.dur(40) }
    }

    Surface {
        anchors.fill: parent
        color: Theme.panel
        headerHeight: Theme.px(60)
    }

    ColumnLayout {
        id: cardColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.spacingXl
        spacing: Theme.spacingM
    }
}

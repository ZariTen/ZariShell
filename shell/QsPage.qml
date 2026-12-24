import QtQuick
import QtQuick.Layouts
import "Icons.js" as Icons

// Panel page: optional back button, glyph, title and
// trailing header controls, then the page body. Fades in when shown; hidden
// pages take no space, so the card resizes around the visible page.
ColumnLayout {
    id: page

    property int codepoint: 0
    property string title: ""
    property bool shown: false
    property bool showBack: true
    property alias bodySpacing: body.spacing
    default property alias content: body.data
    property alias trailing: header.trailing
    signal back

    Layout.fillWidth: true
    spacing: Theme.spacingM
    visible: shown
    onVisibleChanged: if (visible) fadeIn.restart()

    NumberAnimation {
        id: fadeIn
        target: page
        property: "opacity"
        from: 0
        to: 1
        duration: Theme.durMedium
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.standard
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingS

        IconButton {
            visible: page.showBack
            activeFocusOnTab: true
            framed: activeFocus
            Accessible.name: qsTr("Back")
            codepoint: Icons.chevronLeft
            onClicked: page.back()
        }
        PanelHeader {
            id: header
            codepoint: page.codepoint
            title: page.title
            trailingSpacing: page.showBack ? Theme.spacingS : Theme.spacingXs
        }
    }

    ColumnLayout {
        id: body
        Layout.fillWidth: true
        spacing: Theme.spacingS
    }
}

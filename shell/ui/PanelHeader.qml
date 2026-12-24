import QtQuick
import QtQuick.Layouts
import qs

// Title row for panels: glyph + title (+ optional subtitle & trailing items).
// Set prominent: true for dialog headers (40px primary badge + headline title).
RowLayout {
    id: header

    property int codepoint: 0
    property string title: ""
    property string subtitle: ""
    property color subtitleColor: Theme.textSurfaceVariant
    property bool prominent: false
    property alias trailingSpacing: tail.spacing
    default property alias trailing: tail.data

    Layout.fillWidth: true
    spacing: prominent ? Theme.spacingM : Theme.spacingS

    Rectangle {
        visible: header.prominent && header.codepoint !== 0
        Layout.alignment: Qt.AlignVCenter
        implicitWidth: Theme.px(40)
        implicitHeight: Theme.px(40)
        radius: Theme.radiusFull
        color: Theme.primaryContainer

        MdIcon {
            anchors.centerIn: parent
            codepoint: header.codepoint
            color: Theme.textPrimaryContainer
            font.pixelSize: Theme.iconPx(20)
        }
    }

    MdIcon {
        visible: !header.prominent && header.codepoint !== 0
        Layout.alignment: Qt.AlignVCenter
        codepoint: header.codepoint
        color: Theme.accent
    }

    ColumnLayout {
        Layout.alignment: Qt.AlignVCenter
        Layout.fillWidth: true
        spacing: 0

        StyledText {
            Layout.fillWidth: true
            text: header.title
            font.pixelSize: header.prominent ? Theme.fontHeadline : Theme.fontTitle
            font.weight: header.prominent ? Font.Bold : Font.DemiBold
        }
        StyledText {
            Layout.fillWidth: true
            visible: header.subtitle !== ""
            text: header.subtitle
            color: header.subtitleColor
            font.pixelSize: Theme.fontSmall
        }
    }

    RowLayout {
        id: tail
        spacing: Theme.spacingXs
    }
}

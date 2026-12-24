import QtQuick
import QtQuick.Layouts
import "Icons.js" as Icons

// Bottom branding bar shared by the lock screen and greetd greeter.
Item {
    id: bar

    property string brand: "NixOS"
    property real rightMargin: Theme.spacingL
    property alias spacing: row.spacing
    default property alias content: row.data

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: Theme.px(44)

    Surface {
        anchors.fill: parent
        radius: 0
        shadow: false

        RowLayout {
            id: row
            anchors.fill: parent
            anchors.leftMargin: Theme.spacingL
            anchors.rightMargin: bar.rightMargin
            spacing: Theme.spacingM

            MdIcon {
                codepoint: Icons.nixos
                color: Theme.accent
                font.pixelSize: Theme.iconPx(20)
            }
            StyledText {
                text: bar.brand
                font.pixelSize: Theme.fontTitle
                font.weight: Font.DemiBold
            }
        }
    }
}

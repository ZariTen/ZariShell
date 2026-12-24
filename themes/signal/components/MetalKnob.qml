import QtQuick
import qs

// Signal: brushed-metal beveled knob with a centered vertical groove, shared by
// Slider and Switch looks.
Bevel {
    property real grooveWidth: 1

    radius: Theme.radiusSmall
    face: control.hovered ? Qt.lighter(Theme.color("metal", Theme.textSurfaceVariant), 1.1) : Theme.color("metal", Theme.textSurfaceVariant)
    light: Theme.color("metalLight", Theme.textSurface)
    dark: Theme.color("metalDark", Theme.border)
    sunken: control.pressed

    Rectangle {
        anchors.centerIn: parent
        width: parent.grooveWidth
        height: Math.max(parent.grooveWidth, parent.height - Theme.px(8))
        color: Theme.color("metalDark", Theme.border)
    }
}

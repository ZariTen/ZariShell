import QtQuick
import qs

// Signal look for Switch: hardware toggle channel with knurled MetalKnob.
Item {
    id: look

    readonly property real inset: Math.max(2, Theme.px(3))

    Bevel {
        anchors.fill: parent
        radius: Theme.radiusSmall
        face: Theme.inset
        sunken: true
        light: control.activeFocus ? Theme.highlight : Theme.insetEdge
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: look.inset
        radius: Math.max(0, Theme.radiusSmall - 1)
        color: control.checked ? Theme.withAlpha(Theme.highlight, 0.28) : Theme.surfaceContainer
        Behavior on color { ColorAnimation { duration: Theme.durShort } }
    }

    MetalKnob {
        x: control.checked ? parent.width - width - look.inset : look.inset
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(Theme.px(8), parent.width * 0.45)
        height: Math.max(Theme.px(4), parent.height - look.inset * 2)
        grooveWidth: Theme.px(2)
        Behavior on x { NumberAnimation { duration: Theme.durShort } }
    }
}

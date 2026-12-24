import QtQuick
import qs

// Modern: a soft pill. Hover lays a tint wash; `active` adds a stronger wash
// and a tinted edge; press dips the wash. Small buttons are fully round;
// large tiles keep the large radius. `control` is the generic Button.
Rectangle {
    id: look

    readonly property color tint: control.tint

    radius: Math.min(height / 2, Math.max(control.radius, Theme.radiusLarge))
    color: control.framed ? Theme.surfaceContainerHigh : "transparent"
    border.width: control.active ? 1 : 0
    border.color: Theme.withAlpha(look.tint, 0.45)

    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: {
            if (control.pressed)
                return Theme.withAlpha(look.tint, 0.12);
            var strength = control.active ? 0.26 : 0.16;
            return Theme.withAlpha(look.tint, strength * control.level / (control.active ? 0.9 : 0.6));
        }
        Behavior on color { ColorAnimation { duration: Theme.durShort } }
    }
}

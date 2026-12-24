import QtQuick
import qs

// Metro: a flat, opaque-looking tint block; `bordered` adds a 2px edge in
// the tint, forming a keyboard / selection outline. `control` is the
// generic Highlight.
Rectangle {
    readonly property real strength: Math.min(1, control.level)

    radius: control.radius
    color: Theme.withAlpha(control.tint, 0.3 * strength)
    border.width: control.bordered ? 2 : 0
    border.color: Theme.withAlpha(control.tint, strength)
}

import QtQuick
import qs

Rectangle {
    readonly property real strength: Math.min(1, control.level)
    radius: control.radius
    color: Theme.withAlpha(control.tint, 0.15 * strength)
    border.width: control.bordered ? 1 : 0
    border.color: Theme.withAlpha(control.tint, 0.7 * strength)
}

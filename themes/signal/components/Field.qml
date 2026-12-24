import QtQuick
import qs

// Signal look for Field: recessed instrument input bezel.
Bevel {
    face: Theme.inset
    radius: Theme.radius
    sunken: true
    light: control.focused ? Theme.highlight : Theme.insetEdge
    dark: control.focused ? Theme.highlight : Theme.insetBorder
}

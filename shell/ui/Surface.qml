import QtQuick
import qs

// Generic background for bars, panels, cards and dialogs. Children go on top.
// `headerHeight` (px) marks a title area a theme may style (0 = none). The
// look comes from Theme.component("Surface") and reads this item as `control`.
Item {
    id: control

    default property alias content: inner.data
    property real radius: Theme.radiusLarge
    property color color: Theme.bar
    property bool shadow: true
    property bool attachedTop: false
    property bool attachedBottom: false
    property bool attachedLeft: false
    property bool attachedRight: false
    property bool attachedSides: false
    readonly property bool attachLeft: attachedLeft || attachedSides
    readonly property bool attachRight: attachedRight || attachedSides
    property real headerHeight: 0

    clip: attachedTop || attachedBottom || attachLeft || attachRight

    // Extend the look past the screen edge to hide both outer and inner
    // rims, without moving the content or changing the reserved bar size.
    Loader {
        x: control.attachLeft ? -2 : 0
        y: control.attachedTop ? -2 : 0
        width: parent.width + (control.attachLeft ? 2 : 0) + (control.attachRight ? 2 : 0)
        height: parent.height + (control.attachedTop ? 2 : 0) + (control.attachedBottom ? 2 : 0)
        source: Theme.component("Surface")
    }

    Item {
        id: inner
        anchors.fill: parent
    }
}

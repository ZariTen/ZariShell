import QtQuick
import qs

// Generic button. Put content inside; handle `clicked` / `wheel`. Transparent
// at rest unless `active` or `framed`; hover and `active` light it up with
// `tint`. The face comes from Theme.component("Button") and reads this item
// as `control`. Set `passWheel` for buttons inside a scrolling list so the
// wheel scrolls the list instead of stopping at the button.
Item {
    id: control

    default property alias content: contentItem.data
    // Full-color content (previews, artwork) drawn above `content` and never
    // restyled by the theme's ActiveContent effect.
    property alias plainContent: plainItem.data
    property bool active: false
    property bool framed: false        // show the face at rest too
    property bool passWheel: false     // let wheel events reach the parent
    property real radius: Theme.radius
    property color tint: Theme.highlight
    property alias hovered: mouse.containsMouse
    property alias pressed: mouse.pressed
    property alias acceptedButtons: mouse.acceptedButtons
    // Let the theme's "ActiveContent" effect restyle the content while
    // active (e.g. dark glyphs on a solid face). Turn off for full-color
    // content such as app icons.
    property bool restyleContent: true
    // Set false when a caller overrides Return/Enter/Space with custom key logic.
    property bool keyboardActivate: true
    readonly property bool lit: active || mouse.containsMouse

    // 0..1 highlight strength: hover brightens, active stays calm, press dims.
    readonly property real level: {
        if (mouse.pressed)
            return 0.35;
        if (active)
            return mouse.containsMouse ? 1 : 0.9;
        return mouse.containsMouse ? 0.6 : 0;
    }

    signal clicked(var mouse)
    signal wheel(var wheel)

    function activate() {
        if (!enabled)
            return;
        clicked({ button: Qt.LeftButton, x: width / 2, y: height / 2 });
    }

    Accessible.role: Accessible.Button
    Accessible.onPressAction: activate()
    Keys.onReturnPressed: if (keyboardActivate) activate()
    Keys.onEnterPressed: if (keyboardActivate) activate()
    Keys.onSpacePressed: if (keyboardActivate) activate()

    Loader {
        anchors.fill: parent
        source: Theme.component("Button")
    }

    Item {
        id: contentItem

        readonly property Component activeEffect: Theme.effect("ActiveContent")

        anchors.fill: parent
        layer.enabled: control.active && control.restyleContent && activeEffect !== null
        layer.effect: activeEffect
    }

    Item {
        id: plainItem
        anchors.fill: parent
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mouseEvent => control.clicked(mouseEvent)
        onWheel: wheelEvent => {
            wheelEvent.accepted = !control.passWheel;
            control.wheel(wheelEvent);
        }
    }
}

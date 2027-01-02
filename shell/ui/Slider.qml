import QtQuick
import qs

// Generic slider / meter. `value` 0..1 is shown; `moved(value)` fires on click,
// drag and scroll, `released(value)` when a drag ends. `interactive: false`
// makes it a plain meter. `tone` picks the fill: "normal", "accent",
// "warning", "critical" or "muted". The look comes from
// Theme.component("Slider") and reads this item as `control`.
Item {
    id: control

    property real value: 0
    property bool interactive: true
    property string tone: "normal"
    property real step: 0.05
    property bool passWheel: false     // let wheel events scroll parent flickables
    // Set false when a caller overrides Left/Right for custom ranges (e.g. boosted volume).
    property bool keyboardStep: true
    readonly property real shown: drag.pressed ? drag.ratio : Theme.clamp(value, 0, 1)
    readonly property bool hovered: drag.containsMouse
    readonly property bool pressed: drag.pressed

    signal moved(real value)
    signal released(real value)

    function thumbX(thumbWidth) {
        return Theme.clamp(width * shown - thumbWidth / 2, 0, width - thumbWidth);
    }

    implicitHeight: Theme.px(interactive ? 10 : 8)
    Accessible.role: Accessible.Slider
    Keys.onLeftPressed: if (interactive && keyboardStep) moved(Theme.clamp(value - step, 0, 1))
    Keys.onRightPressed: if (interactive && keyboardStep) moved(Theme.clamp(value + step, 0, 1))

    Loader {
        anchors.fill: parent
        // Load the look once the control has its size, so a new row shows its
        // fill at the value instead of animating it in from zero width.
        active: control.width > 0
        source: Theme.component("Slider")
    }

    MouseArea {
        id: drag
        property real ratio: 0
        anchors.fill: parent
        anchors.topMargin: Theme.px(-6)
        anchors.bottomMargin: Theme.px(-6)
        enabled: control.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function ratioAt(mouseX) { return Theme.clamp(mouseX / width, 0, 1); }
        onPressed: mouse => {
            ratio = ratioAt(mouse.x);
            control.moved(ratio);
        }
        onPositionChanged: mouse => {
            if (pressed) {
                ratio = ratioAt(mouse.x);
                control.moved(ratio);
            }
        }
        onReleased: mouse => control.released(ratioAt(mouse.x))
        onWheel: wheel => {
            if (control.passWheel) {
                wheel.accepted = false;
                return;
            }
            var delta = wheel.angleDelta.y > 0 ? control.step : -control.step;
            control.moved(Theme.clamp(control.value + delta, 0, 1));
        }
    }
}

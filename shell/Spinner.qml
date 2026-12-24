import QtQuick
import "Icons.js" as Icons

// Rotating busy glyph (md-loading). Hidden while `running` is false.
MdIcon {
    id: spinner

    property bool running: true

    codepoint: Icons.loading
    visible: running

    RotationAnimator on rotation {
        from: 0
        to: 360
        duration: 1000
        loops: Animation.Infinite
        running: spinner.running
    }
}

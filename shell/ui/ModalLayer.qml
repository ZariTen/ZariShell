import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

// Full-screen interactive layer-shell surface with exclusive keyboard focus
// and immediate input-mask release while fading out.
PanelWindow {
    id: layer

    property bool active: false
    property bool keepVisible: false
    property bool scrimVisible: false
    property color scrimColor: Theme.scrim
    property bool dismissOnScrim: true
    property string layerNamespace: "shell-panel"

    screen: ShellState.focusedScreen()
    visible: active || keepVisible
    color: "transparent"
    aboveWindows: true
    exclusionMode: ExclusionMode.Ignore
    // Drop input immediately while fading out so Hyprland refocuses the
    // current workspace instead of hitting the closing layer surface.
    mask: active ? null : emptyMask
    readonly property Region emptyMask: Region {}

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    WlrLayershell.namespace: layerNamespace
    WlrLayershell.keyboardFocus: active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Rectangle {
        anchors.fill: parent
        visible: layer.scrimVisible
        color: layer.scrimColor
        opacity: layer.active ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.durMedium } }
    }

    MouseArea {
        anchors.fill: parent
        visible: layer.dismissOnScrim
        onClicked: ShellState.close()
    }
}

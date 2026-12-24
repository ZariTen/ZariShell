pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "Icons.js" as Icons

// HSV accent color picker (saturation/value square, hue bar, and hyprpicker
// screen eyedropper) lazily loaded under an "accent" SettingsRow.
ColumnLayout {
    id: picker

    property real pickHue: 0
    property real pickSaturation: 0
    property real pickValue: 0
    readonly property real pickMarkerRadius: Theme.px(7)
    // Reload markers whenever the accent changes outside this picker.
    readonly property string pickerSeed: visible ? Theme.accentSeed.toString() : ""

    signal eyedropperStarted()
    signal eyedropperFinished()

    spacing: Theme.spacingS

    // Load the markers from the accent in use, unless it is the picker's own
    // last pick: reading that back would round the markers, and a gray or
    // black (no hue) would reset the hue to red.
    function loadFromAccent() {
        var seed = Theme.accentSeed;
        if (seed.toString() === Qt.hsva(pickHue, pickSaturation, pickValue, 1).toString())
            return;
        if (seed.hsvHue >= 0)
            pickHue = seed.hsvHue;
        pickSaturation = seed.hsvSaturation;
        pickValue = seed.hsvValue;
    }

    // Position on a picker track as 0..1. Both ends are inset by the marker
    // radius, so the marker stays inside and the extremes are easy to hit.
    function trackRatio(position, length) {
        return Theme.clamp((position - pickMarkerRadius) / (length - 2 * pickMarkerRadius), 0, 1);
    }

    // Save every pick as #rrggbb.
    function pickColor(hue, saturation, value) {
        pickHue = Theme.clamp(hue, 0, 1);
        pickSaturation = Theme.clamp(saturation, 0, 1);
        pickValue = Theme.clamp(value, 0, 1);
        Settings.set("accent", Qt.hsva(pickHue, pickSaturation, pickValue, 1).toString());
    }

    Component.onCompleted: loadFromAccent()
    onPickerSeedChanged: if (visible) loadFromAccent()

    // Eyedropper: hide the panel, let hyprpicker pick from the screen, then
    // reopen the panel. An empty result (Escape) changes nothing.
    // The delay lets the panel fade out first so it is not in the frozen frame.
    Timer {
        id: eyedropperDelay
        interval: Theme.durMedium + 100
        onTriggered: screenColorPicker.running = true
    }

    Process {
        id: screenColorPicker
        command: ["hyprpicker", "--format=hex", "--lowercase-hex", "--no-fancy", "--quiet"]
        stdout: StdioCollector {
            onStreamFinished: {
                var pickedHex = text.trim();
                if (/^#[0-9a-f]{6}$/.test(pickedHex))
                    Settings.set("accent", pickedHex);
                ShellState.panel = "settings";
                picker.eyedropperFinished();
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                picker.eyedropperFinished();
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Theme.radius
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "white" }
            GradientStop { position: 1; color: Qt.hsva(picker.pickHue, 1, 1, 1) }
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: "black" }
            }
        }
        Rectangle {
            x: picker.pickSaturation * (parent.width - width)
            y: (1 - picker.pickValue) * (parent.height - height)
            width: picker.pickMarkerRadius * 2
            height: width
            radius: Theme.radiusFull
            color: Qt.hsva(picker.pickHue, picker.pickSaturation, picker.pickValue, 1)
            border.width: 2
            border.color: "white"
        }
        MouseArea {
            anchors.fill: parent
            preventStealing: true
            onPressed: mouse => picker.pickColor(picker.pickHue, picker.trackRatio(mouse.x, width), 1 - picker.trackRatio(mouse.y, height))
            onPositionChanged: mouse => picker.pickColor(picker.pickHue, picker.trackRatio(mouse.x, width), 1 - picker.trackRatio(mouse.y, height))
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.spacingS
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Theme.px(14)
            radius: Theme.radiusFull
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0 / 6; color: Qt.hsva(0 / 6, 1, 1, 1) }
                GradientStop { position: 1 / 6; color: Qt.hsva(1 / 6, 1, 1, 1) }
                GradientStop { position: 2 / 6; color: Qt.hsva(2 / 6, 1, 1, 1) }
                GradientStop { position: 3 / 6; color: Qt.hsva(3 / 6, 1, 1, 1) }
                GradientStop { position: 4 / 6; color: Qt.hsva(4 / 6, 1, 1, 1) }
                GradientStop { position: 5 / 6; color: Qt.hsva(5 / 6, 1, 1, 1) }
                GradientStop { position: 6 / 6; color: Qt.hsva(0, 1, 1, 1) }
            }
            Rectangle {
                x: picker.pickHue * (parent.width - width)
                anchors.verticalCenter: parent.verticalCenter
                width: picker.pickMarkerRadius * 2
                height: width
                radius: Theme.radiusFull
                color: Qt.hsva(picker.pickHue, 1, 1, 1)
                border.width: 2
                border.color: "white"
            }
            MouseArea {
                anchors.fill: parent
                preventStealing: true
                onPressed: mouse => picker.pickColor(picker.trackRatio(mouse.x, width), picker.pickSaturation, picker.pickValue)
                onPositionChanged: mouse => picker.pickColor(picker.trackRatio(mouse.x, width), picker.pickSaturation, picker.pickValue)
            }
        }

        // Eyedropper: pick the accent from anywhere on screen.
        IconButton {
            implicitWidth: Theme.px(30)
            radius: Theme.radiusFull
            codepoint: Icons.eyedropper
            icon.color: Theme.textSurfaceVariant
            onClicked: {
                picker.eyedropperStarted();
                ShellState.close();
                eyedropperDelay.start();
            }
        }
    }
}

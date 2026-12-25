import QtQuick
import qs

// Neutral backdrop: the wallpaper (or the plain surface color) under a scrim.
Rectangle {
    color: Theme.surface

    Image {
        readonly property int decodeMax: Math.max(1, Math.round(Math.max(control.width, control.height) * Screen.devicePixelRatio))
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: decodeMax
        sourceSize.height: decodeMax
        source: control.width > 0 ? control.source : ""
        asynchronous: true
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
    }
}

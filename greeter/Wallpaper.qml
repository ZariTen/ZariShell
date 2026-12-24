pragma Singleton
import QtQuick
import Quickshell

// Greeter override of the shell's Wallpaper singleton (same API, so the shared
// Theme.qml derives its hue from it). When `services.zarishell.greeter.wallpaper`
// is configured, the Nix package copies it to "wallpaper" and sets hasWallpaper;
// otherwise path is empty and the Backdrop shows the theme's fallback.
QtObject {
    readonly property bool hasWallpaper: false
    property string path: hasWallpaper ? Quickshell.shellPath("wallpaper") : ""
}

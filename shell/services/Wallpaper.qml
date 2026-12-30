pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Wallpaper folder and default image. Set by the Home Manager module through
// ZARISHELL_WALLPAPER_DIR / ZARISHELL_WALLPAPER; the picker's saved choice
// (statePath("wallpaper")) overrides the default at runtime.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("ZARISHELL_WALLPAPER_DIR")
        || (Quickshell.env("HOME") + "/Pictures/Wallpapers")
    property string localPath: Quickshell.env("ZARISHELL_WALLPAPER") || ""
    readonly property bool bingEnabled: Settings.get("bingWallpaper", false)
    property string path: bingEnabled && bingPath !== "" ? bingPath : localPath

    property string bingPath: ""
    readonly property string bingResolution: {
        // The final filename suffix is the rendition that actually downloaded.
        var rendition = bingPath.split("-").pop().replace(".jpg", "");
        return rendition === "UHD" ? "3840 × 2160" : rendition.replace("x", " × ");
    }
    property string day: Qt.formatDate(ClockFormat.now, "yyyyMMdd")
    // One UHD image feeds all backgrounds, the lock screen and the accent
    // sampler; Bing's lower-resolution renditions are heavily compressed or
    // watermarked, and Background/Backdrop cap decode size per display.
    readonly property string size: bingEnabled ? "UHD" : ""
    readonly property string request: size ? day + "-" + size : ""
    readonly property bool retryPending: retry.running
    readonly property bool downloading: download.running

    onRequestChanged: Qt.callLater(refresh)
    Component.onCompleted: Qt.callLater(refresh)

    function refresh() {
        retry.stop();
        if (!request || download.running)
            return;
        download.key = request;
        download.command = ["bash", Quickshell.shellDir + "/scripts/bing-wallpaper.sh",
                            Quickshell.cachePath("bing"), day, size];
        download.running = true;
    }

    Timer {
        id: retry
        interval: 15 * 60 * 1000
        onTriggered: root.refresh()
    }

    Process {
        id: download
        property string key
        stdout: SplitParser {
            onRead: data => {
                if (download.key === root.request && data !== "")
                    root.bingPath = data;
            }
        }
        onExited: (code, status) => {
            // Midnight or toggling Bing may have superseded this download.
            if (key !== root.request)
                Qt.callLater(root.refresh);
            else if (code !== 0 || status !== 0)
                retry.start();
        }
    }
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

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
    property string day: Qt.formatDate(clock.date, "yyyyMMdd")
    readonly property string size: bingEnabled && Quickshell.screens.length ? bingSize(Quickshell.screens) : ""
    readonly property string request: size ? day + "-" + size : ""
    readonly property bool retryPending: retry.running
    readonly property bool downloading: download.running

    // One image feeds all backgrounds, the lock screen and the accent sampler.
    // Choose the smallest Bing rendition that covers every physical pixel.
    function bingSize(screens) {
        var width = 0, height = 0;
        for (var screen of screens) {
            width = Math.max(width, Math.round(screen.width * screen.devicePixelRatio));
            height = Math.max(height, Math.round(screen.height * screen.devicePixelRatio));
        }
        if (height > width && width <= 1080 && height <= 1920) return "1080x1920";
        if (width <= 1280 && height <= 720) return "1280x720";
        if (width <= 1366 && height <= 768) return "1366x768";
        if (width <= 1920 && height <= 1080) return "1920x1080";
        if (width <= 1920 && height <= 1200) return "1920x1200";
        return "UHD";
    }

    // Watch the local calendar rather than counting 24 hours from startup.
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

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
            // A screen change or midnight may have superseded this download.
            if (key !== root.request)
                Qt.callLater(root.refresh);
            else if (code !== 0 || status !== 0)
                retry.start();
        }
    }
}

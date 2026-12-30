import QtQuick
import Quickshell
import "TestHelpers.js" as T

ShellRoot {
    WallpaperPicker { id: picker }

    Component.onCompleted: ShellState.panel = "wallpaper"
    Timer {
        interval: 400
        running: true
        onTriggered: {
            var window = picker.windows?.[0];
            var toggle = window && T.find(window.contentItem, item => item.visible && item.Accessible.name === "Bing wallpaper of the day");
            if (!toggle || toggle.checked) {
                console.error("FAIL: Wallpapers must offer an opt-in Bing switch");
                Qt.exit(1);
                return;
            }
            // The theme's Switch look draws its own focus state; the picker must not wrap it in a second ring.
            if (toggle.children.some(item => item.radius !== undefined && item.radius >= toggle.height / 2
                    && item.border !== undefined && item.border.width > 0)) {
                console.error("FAIL: The Bing switch must rely on the theme focus look, not an extra ring");
                Qt.exit(1);
                return;
            }
            var original = Wallpaper.path;
            toggle.Accessible.toggleAction();
            if (!toggle.checked || !Settings.get("bingWallpaper", false) || Wallpaper.size !== "UHD") {
                console.error("FAIL: Turning Bing on must save the preference and request UHD");
                Qt.exit(1);
                return;
            }
            toggle.Accessible.toggleAction();
            if (toggle.checked || Wallpaper.path !== original || Wallpaper.size !== "") {
                console.error("FAIL: Turning Bing off must restore the local wallpaper");
                Qt.exit(1);
                return;
            }
            if (!Quickshell.env("BING_FIXTURE") || !Wallpaper.day) {
                console.error("FAIL: Expected a daily refresh (run via tests/run-bing-wallpaper.sh)");
                Qt.exit(1);
                return;
            }
            Wallpaper.day = "20261231";
            toggle.Accessible.toggleAction();
            advance.start();
        }
    }

    Timer {
        id: advance
        interval: 50
        repeat: true
        property int step: 0
        property int attempts: 0
        onTriggered: {
            if (++attempts > 100) {
                console.error("FAIL: daily wallpaper step", step, Wallpaper.path);
                Qt.exit(1);
            } else if (step === 0 && Wallpaper.path.endsWith("/20261231-UHD-UHD.jpg")) {
                if (Wallpaper.bingResolution !== "3840 × 2160") {
                    console.error("FAIL: Expected UHD resolution label, got", Wallpaper.bingResolution);
                    Qt.exit(1);
                    return;
                }
                Wallpaper.day = "20270101";
                step++;
            } else if (step === 1 && Wallpaper.path.endsWith("/20270101-UHD-1920x1080.jpg")) {
                if (Wallpaper.bingResolution !== "1920 × 1080") {
                    console.error("FAIL: Expected fallback resolution label, got", Wallpaper.bingResolution);
                    Qt.exit(1);
                    return;
                }
                Wallpaper.day = "20270102";
                step++;
            } else if (step === 2 && Wallpaper.retryPending && Wallpaper.path.endsWith("/20270101-UHD-1920x1080.jpg")) {
                var panel = picker.windows[0].contentItem;
                if (!T.find(panel, item => item.visible && item.text?.includes("retry") && item.width > 0)
                    || !T.find(panel, item => item.visible && item.source?.toString().includes("20270101-") && item.status === Image.Ready)) {
                    console.error("FAIL: Show retry status alongside the last cached preview");
                    Qt.exit(1);
                    return;
                }
                picker.select(Wallpaper.dir + "/local.jpg");
                step++;
            } else if (step === 3 && !Wallpaper.bingEnabled && !Wallpaper.retryPending
                       && Wallpaper.path === Wallpaper.dir + "/local.jpg") {
                console.log("PASS QML regression tests: Bing switch, resolution, local rollover, delayed feed and manual selection");
                Qt.quit();
            }
        }
    }
}

import QtQuick
import Quickshell

ShellRoot {
    WallpaperPicker { id: picker }

    function find(item, matches) {
        if (item.visible && matches(item))
            return item;
        for (var child of item.children) {
            var found = find(child, matches);
            if (found) return found;
        }
        return null;
    }

    Component.onCompleted: ShellState.panel = "wallpaper"
    Timer {
        interval: 400
        running: true
        onTriggered: {
            var window = picker.windows?.[0];
            var toggle = window && find(window.contentItem, item => item.Accessible.name === "Bing wallpaper of the day");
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
            if (!toggle.checked || !Settings.get("bingWallpaper", false)) {
                console.error("FAIL: Turning Bing on must save the preference");
                Qt.exit(1);
                return;
            }
            toggle.Accessible.toggleAction();
            if (toggle.checked || Wallpaper.path !== original) {
                console.error("FAIL: Turning Bing off must restore the local wallpaper");
                Qt.exit(1);
                return;
            }
            function size(w, h, scale = 1) {
                return { width: w, height: h, devicePixelRatio: scale };
            }
            var hd = size(1920, 1080);
            var portrait = size(1080, 1920);
            if (!Wallpaper.bingSize || Wallpaper.bingSize([hd]) !== "1920x1080"
                || Wallpaper.bingSize([portrait]) !== "1080x1920"
                || Wallpaper.bingSize([size(1920, 1200)]) !== "1920x1200"
                || Wallpaper.bingSize([size(1366, 768)]) !== "1366x768"
                || Wallpaper.bingSize([hd, portrait]) !== "UHD"
                || Wallpaper.bingSize([hd, size(1920, 1080, 2)]) !== "UHD"
                || Wallpaper.bingSize([size(2560, 1440)]) !== "UHD") {
                console.error("FAIL: Choose a Bing image covering all physical screen sizes");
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
            } else if (step === 0 && Wallpaper.path.includes("20261231-")) {
                Wallpaper.day = "20270101";
                step++;
            } else if (step === 1 && Wallpaper.path.includes("20270101-")) {
                Wallpaper.day = "20270102";
                step++;
            } else if (step === 2 && Wallpaper.retryPending && Wallpaper.path.includes("20270101-")) {
                var panel = picker.windows[0].contentItem;
                if (!find(panel, item => item.text?.includes("retry") && item.width > 0)
                    || !find(panel, item => item.source?.toString().includes("20270101-") && item.status === Image.Ready)) {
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

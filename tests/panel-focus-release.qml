import QtQuick
import Quickshell
import "TestHelpers.js" as T

ShellRoot {
    DropPanel { id: drop; name: "testdrop" }
    SettingsPanel { id: settings }
    WallpaperPicker { id: wallpaper }
    MediaPanel { id: media }

    Timer {
        id: phase1
        interval: 200
        running: true
        onTriggered: {
            try {
                Settings.set("reduceMotion", false);

                ["bar/Bar.qml", "panels/Toasts.qml", "panels/Overlay.qml", "panels/NotificationCenter.qml", "panels/AuthDialog.qml"].forEach(file => {
                    var component = Qt.createComponent(Qt.resolvedUrl(file));
                    T.check(component.status === Component.Ready, file + " must compile cleanly: " + component.errorString());
                });

                T.check(!ShellState.modalOpen && !ShellState.modalInputGuard, "Modal guard must start inactive");
                T.check(settings.window.mask !== null, "Closed settings panel must keep an empty input mask");
                T.check(drop.mask !== null, "Closed DropPanel must keep an empty input mask");

                ShellState.panel = "settings";
                T.check(ShellState.modalOpen && ShellState.modalInputGuard, "Opening settings must activate modal guard");
                T.check(settings.window.mask === null, "Open settings panel must accept full input");

                ShellState.close();
                T.check(!ShellState.modalOpen && ShellState.modalInputGuard, "Modal guard must hold briefly while releasing focus");
                T.check(settings.window.mask !== null, "Closing settings panel must drop input immediately");

                ShellState.panel = "testdrop";
                T.check(ShellState.modalOpen && ShellState.modalInputGuard, "Reopening during guard must keep guard active");
                T.check(drop.mask === null, "Open DropPanel must accept full input");

                ShellState.close();
                T.check(drop.mask !== null, "Closing DropPanel must drop input immediately");

                ShellState.panel = "wallpaper";
                T.check(wallpaper.windows.length > 0, "Wallpaper picker must instantiate per-screen windows");
                var focusedWallpaper = wallpaper.windows.find(win => win.focusedHere);
                T.check(focusedWallpaper !== undefined && focusedWallpaper.mask === null, "Open wallpaper picker must accept full input");
                ShellState.close();
                T.check(focusedWallpaper.mask !== null, "Closing wallpaper picker must drop input immediately");

                phase2.start();
                return;
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }

    Timer {
        id: phase2
        interval: 200
        onTriggered: {
            try {
                T.check(!ShellState.modalOpen && !ShellState.modalInputGuard, "Modal guard must release after focus handoff");

                ShellState.polkitActive = true;
                T.check(ShellState.modalOpen && ShellState.modalInputGuard, "Active polkit dialog must engage modal guard");
                ShellState.polkitActive = false;
                T.check(ShellState.modalInputGuard, "Polkit close must hold modal guard briefly");

                phase3.start();
                return;
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }

    Timer {
        id: phase3
        interval: 200
        onTriggered: {
            try {
                T.check(!ShellState.modalOpen && !ShellState.modalInputGuard, "Polkit modal guard must release after timer");
                console.log("PASS QML regression tests: panel focus release masks");
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }
}

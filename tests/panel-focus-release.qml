import QtQuick
import Quickshell

ShellRoot {
    function check(condition, message) {
        if (!condition)
            throw new Error(message);
    }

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

                ["Bar.qml", "Toasts.qml", "Overlay.qml", "NotificationCenter.qml", "AuthDialog.qml"].forEach(file => {
                    var component = Qt.createComponent(Qt.resolvedUrl(file));
                    check(component.status === Component.Ready, file + " must compile cleanly: " + component.errorString());
                });

                check(!ShellState.modalOpen && !ShellState.modalInputGuard, "Modal guard must start inactive");
                check(settings.window.mask !== null, "Closed settings panel must keep an empty input mask");
                check(drop.mask !== null, "Closed DropPanel must keep an empty input mask");

                ShellState.panel = "settings";
                check(ShellState.modalOpen && ShellState.modalInputGuard, "Opening settings must activate modal guard");
                check(settings.window.mask === null, "Open settings panel must accept full input");

                ShellState.close();
                check(!ShellState.modalOpen && ShellState.modalInputGuard, "Modal guard must hold briefly while releasing focus");
                check(settings.window.mask !== null, "Closing settings panel must drop input immediately");

                ShellState.panel = "testdrop";
                check(ShellState.modalOpen && ShellState.modalInputGuard, "Reopening during guard must keep guard active");
                check(drop.mask === null, "Open DropPanel must accept full input");

                ShellState.close();
                check(drop.mask !== null, "Closing DropPanel must drop input immediately");

                ShellState.panel = "wallpaper";
                check(wallpaper.windows.length > 0, "Wallpaper picker must instantiate per-screen windows");
                var focusedWallpaper = wallpaper.windows.find(win => win.focusedHere);
                check(focusedWallpaper !== undefined && focusedWallpaper.mask === null, "Open wallpaper picker must accept full input");
                ShellState.close();
                check(focusedWallpaper.mask !== null, "Closing wallpaper picker must drop input immediately");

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
                check(!ShellState.modalOpen && !ShellState.modalInputGuard, "Modal guard must release after focus handoff");

                ShellState.polkitActive = true;
                check(ShellState.modalOpen && ShellState.modalInputGuard, "Active polkit dialog must engage modal guard");
                ShellState.polkitActive = false;
                check(ShellState.modalInputGuard, "Polkit close must hold modal guard briefly");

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
                check(!ShellState.modalOpen && !ShellState.modalInputGuard, "Polkit modal guard must release after timer");
                console.log("PASS QML regression tests: panel focus release masks");
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }
}

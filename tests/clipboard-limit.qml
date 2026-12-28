import QtQuick
import Quickshell
import "TestHelpers.js" as T

ShellRoot {
    ClipboardWatcher { id: watcher }
    property int step: 0

    Timer {
        interval: 150
        repeat: true
        running: true
        onTriggered: {
            try {
                if (step === 0) {
                    T.check(Settings.clipboardHistoryLimit === 80, "Clipboard limit must default to 80");
                    T.check(watcher.watching, "Watcher must start when clipboard history is enabled");
                    ClipboardHistory.refresh();
                } else if (step === 1) {
                    T.check(ClipboardHistory.ids.length === 80, "Default refresh must load 80 entries");
                    Settings.set("clipboardHistoryLimit", 250);
                } else if (step === 2) {
                    T.check(Settings.clipboardHistoryLimit === 250, "Limit must update to 250");
                    T.check(watcher.watching, "Watcher must restart with updated limit");
                    ClipboardHistory.refresh();
                } else if (step === 3) {
                    T.check(ClipboardHistory.ids.length === 120, "Higher limit must allow loading all 120 entries");
                    Settings.set("clipboardHistoryLimit", 15);
                } else if (step === 4) {
                    T.check(ClipboardHistory.ids.length === 15 && ClipboardHistory.previews.length === 15, "Lowering limit must immediately trim cached entries");
                    T.check(watcher.watching, "Watcher must restart with lowered limit");
                    Settings.set("clipboardHistoryLimit", 1200);
                    T.check(Settings.clipboardHistoryLimit === 999, "Limit above 999 must clamp to 999");
                    Settings.set("clipboardHistoryLimit", 0);
                    T.check(Settings.clipboardHistoryLimit === 1, "Limit below 1 must clamp to 1");
                    Settings.set("clipboardHistory", false);
                    Settings.set("clipboardHistoryLimit", 999);
                } else if (step === 5) {
                    T.check(!watcher.watching && !watcher.restartPending, "Changing limit while disabled must not start watcher");
                    Settings.set("clipboardHistory", true);
                } else if (step === 6) {
                    T.check(watcher.watching, "Re-enabling must start watcher with saved limit 999");
                    console.log("PASS QML regression tests: clipboard history max size");
                    Qt.quit();
                }
                step++;
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
                Qt.quit();
            }
        }
    }
}

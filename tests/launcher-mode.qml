import QtQuick
import Quickshell

ShellRoot {
    Timer {
        interval: 30
        running: true
        onTriggered: {
            try {
                if (Settings.useSystemdScope !== "auto") throw new Error("Scope mode must default to auto");
                Settings.set("useSystemdScope", false);
                if (Settings.useSystemdScope !== "false") throw new Error("False must bypass systemd");
                Settings.set("useSystemdScope", true);
                if (Settings.useSystemdScope !== "true") throw new Error("True must force systemd");
                Settings.set("useSystemdScope", "invalid");
                if (Settings.useSystemdScope !== "auto") throw new Error("Invalid mode must fall back to auto");
                console.log("PASS QML regression tests: reactive launcher scope setting");
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }
}

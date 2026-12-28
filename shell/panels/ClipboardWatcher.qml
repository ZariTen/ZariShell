import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Background wl-paste watcher feeding cliphist while clipboard history is enabled.
Scope {
    id: root
    readonly property bool enabled: Settings.clipboardHistory
    readonly property int maxItems: Settings.clipboardHistoryLimit
    readonly property bool shouldWatch: enabled && !ClipboardHistory.clearing
    property bool restartOnExit: false
    // Test hooks: read by tests/clipboard-privacy.qml.
    readonly property bool watching: watcher.running
    readonly property bool restartPending: restart.running

    onShouldWatchChanged: {
        restart.stop();
        restartOnExit = false;
        watcher.running = shouldWatch;
    }

    onMaxItemsChanged: {
        if (!shouldWatch)
            return;
        restart.stop();
        if (watcher.running) {
            restartOnExit = true;
            watcher.running = false;
        } else if (!restartOnExit) {
            watcher.running = true;
        }
    }

    Process {
        id: watcher
        // With no intermediate flock process, stopping the watcher terminates
        // wl-paste itself; already spawned stores still inherit the lock.
        command: [
            "sh", "-c",
            'if ! command -v flock >/dev/null; then exec wl-paste --watch cliphist -max-items "$2" store; fi; mkdir -p -- "${1%/*}" && exec flock -s -F -- "$1" wl-paste --watch cliphist -max-items "$2" store',
            "clipboard-watch",
            ClipboardHistory.lockPath,
            String(root.maxItems)
        ]
        running: root.shouldWatch

        onRunningChanged: {
            if (!running && root.shouldWatch && !root.restartOnExit)
                restart.restart();
        }

        onExited: {
            if (root.restartOnExit) {
                root.restartOnExit = false;
                if (root.shouldWatch)
                    Qt.callLater(() => { if (root.shouldWatch && !watcher.running) watcher.running = true; });
            }
        }
    }

    Timer {
        id: restart
        interval: 1000
        onTriggered: if (root.shouldWatch) watcher.running = true
    }
}

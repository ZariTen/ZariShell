import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs

// Session lock (ext-session-lock) with configurable PAM authentication.
// `ipc call lock lock` locks; a successful auth unlocks.
// Set QS_LOCK_PREVIEW=1 to show a harmless, non-locking preview window.
Scope {
    id: root

    // -- State --------------------------------------------------------------
    property bool locked: false
    property bool busy: false
    property string errorText: ""
    property string pending: ""
    readonly property alias pamService: pam.config
    readonly property bool preview: Quickshell.env("QS_LOCK_PREVIEW") === "1"

    // -- Signals ------------------------------------------------------------
    signal failed

    // -- Helper functions ---------------------------------------------------
    function lock() {
        errorText = "";
        ShellState.close();
        locked = true;
    }

    function tryUnlock(password) {
        if (preview) {
            errorText = qsTr("Incorrect password");
            failed();
            return;
        }
        if (busy || password === "")
            return;
        pending = password;
        busy = true;
        errorText = "";
        if (!pam.start()) {
            busy = false;
            pending = "";
            errorText = qsTr("Authentication unavailable");
            failed();
        }
    }

    // -- Visual tree --------------------------------------------------------
    WlSessionLock {
        locked: root.locked

        WlSessionLockSurface {
            color: Theme.backdrop

            LockSurface {
                anchors.fill: parent
                lock: root
            }
        }
    }

    // Preview (testing only): same UI in an ordinary overlay, no real lock.
    LazyLoader {
        active: root.preview

        PanelWindow {
            screen: Quickshell.screens[0]
            color: Theme.backdrop
            aboveWindows: true
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "shell-lock-preview"

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            LockSurface {
                anchors.fill: parent
                lock: root
            }
        }
    }

    // -- Background objects -------------------------------------------------
    PamContext {
        id: pam
        config: Quickshell.env("ZARISHELL_PAM_SERVICE") || "hyprlock"

        onPamMessage: {
            if (pam.responseRequired) {
                pam.respond(root.pending);
                root.pending = "";
            } else if (pam.messageIsError) {
                root.errorText = pam.message;
            }
        }

        onCompleted: result => {
            root.busy = false;
            root.pending = "";
            if (result === PamResult.Success) {
                root.errorText = "";
                root.locked = false;
            } else {
                root.errorText = qsTr("Incorrect password");
                root.failed();
            }
        }

        onError: error => {
            root.busy = false;
            root.pending = "";
            root.errorText = qsTr("Authentication error");
            root.failed();
        }
    }

    Connections {
        target: ShellState
        function onLockRequested() {
            root.lock();
        }
    }

    IpcHandler {
        target: "lock"

        function lock(): void {
            root.lock();
        }
    }
}

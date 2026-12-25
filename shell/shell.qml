//@ pragma UseQApplication
import QtQuick
import Quickshell
import qs

ShellRoot {
    id: root

    // Keep only the active (or currently fading-out) modal panel mounted so
    // closed panels release their QML trees and Wayland/EGL window surfaces.
    property string livePanel: ""

    Component.onCompleted: if (ShellState.panel !== "") livePanel = ShellState.panel

    Connections {
        target: ShellState
        function onPanelChanged() {
            if (ShellState.panel !== "") {
                unloadTimer.stop();
                root.livePanel = ShellState.panel;
            } else if (root.livePanel !== "") {
                unloadTimer.restart();
            }
        }
    }

    Timer {
        id: unloadTimer
        interval: Theme.durLong + 150
        onTriggered: if (ShellState.panel === "") root.livePanel = ""
    }

    Background {}
    Bar {}
    Overlay {}
    WallpaperPicker {}
    Toasts {}
    AuthDialog {}
    MediaKeys {}
    Lock {}
    ClipboardWatcher {}

    LazyLoader { active: root.livePanel === "tray"; TrayPanel {} }
    LazyLoader { active: root.livePanel === "notifications"; NotificationCenter {} }
    LazyLoader { active: root.livePanel === "media"; MediaPanel {} }
    LazyLoader { active: root.livePanel === "quicksettings"; QuickSettings {} }
    LazyLoader { active: root.livePanel === "power"; PowerMenu {} }
    LazyLoader { active: root.livePanel === "calendar"; Calendar {} }
    LazyLoader { active: root.livePanel === "sysmon"; SysMon {} }
    LazyLoader { active: root.livePanel === "settings"; SettingsPanel {} }
}

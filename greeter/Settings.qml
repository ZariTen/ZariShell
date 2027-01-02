pragma Singleton
import QtQuick
import Quickshell

// Greeter stand-in for the shell's Settings singleton (same get() API).
// The greeter runs as the greeter user and cannot read the user's
// settings.json, so it always uses the theme values.
Singleton {
    readonly property var values: ({})
    readonly property bool invalid: false
    readonly property string useSystemdScope: "auto"
    readonly property int notificationTimeout: 5000
    readonly property int notificationHistoryLimit: 50
    readonly property int notificationPopupLimit: 4
    readonly property var diskMounts: ["/"]
    readonly property bool sysmonShowCpu: true
    readonly property bool sysmonShowMemory: true
    readonly property bool sysmonShowGpu: true
    readonly property bool sysmonShowGpuMemory: true
    readonly property bool sysmonShowDisks: true
    readonly property bool sysmonShowTemperatures: true
    readonly property bool clipboardHistory: true
    readonly property int clipboardHistoryLimit: 80

    function get(key, fallback) {
        return fallback;
    }
}

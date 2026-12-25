pragma Singleton
import QtQml
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs

// Keyboard layouts of Hyprland's main keyboard, from `hyprctl devices -j`
// (layout "us,br", variant "intl,abnt2", active_layout_index). Layout updates
// are event-driven (activelayout, configreloaded); Caps Lock reads kernel LED
// sysfs files via FileView (zero forks) with hyprctl fallback when unavailable.
Singleton {
    id: root

    readonly property bool available: !!Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
    property string device: ""        // main keyboard name
    property var codes: []             // short code per layout: "US", "BR"
    property int index: 0              // active layout
    property string keymap: ""         // active layout's long name
    property bool capsLock: false
    property var capsLedPaths: []
    property bool ledsProbed: false
    readonly property bool useSysfsCaps: ledsProbed && capsLedPaths.length > 0
    readonly property bool several: codes.length > 1
    readonly property string code: codes.length > 0 ? codes[Theme.clamp(index, 0, codes.length - 1)] : ""

    signal switched(string code, string keymap)

    function arraysEqual(first, second) {
        if (first.length !== second.length)
            return false;
        for (var i = 0; i < first.length; i++) {
            if (first[i] !== second[i])
                return false;
        }
        return true;
    }

    function refresh() {
        if (available && !query.running) {
            query.startedSuccessfully = false;
            query.running = true;
        }
    }

    function probeCapsLeds() {
        if (available && !ledProbe.running)
            ledProbe.running = true;
    }

    function updateCapsFromLeds() {
        var active = false;
        for (var i = 0; i < ledViews.count; i++) {
            var reader = ledViews.objectAt(i);
            if (reader && reader.capsOn) {
                active = true;
                break;
            }
        }
        if (root.capsLock !== active)
            root.capsLock = active;
    }

    function pollCapsLeds() {
        for (var i = 0; i < ledViews.count; i++) {
            var reader = ledViews.objectAt(i);
            if (reader)
                reader.reload();
        }
    }

    function next() {
        if (device === "")
            return;
        switcher.command = ["hyprctl", "switchxkblayout", device, "next"];
        switcher.running = true;
    }

    // "br(abnt2)" -> "BR"; a layout listed twice gets its variant: "US INTL".
    function shortCodes(layoutList, variantList) {
        var layouts = layoutList.split(",").map(layout => layout.trim().replace(/\(.*$/, "").toUpperCase());
        var variants = variantList.split(",");
        return layouts.map((layout, i) => {
            var variant = (variants[i] || "").trim().toUpperCase();
            var repeated = layouts.indexOf(layout) !== layouts.lastIndexOf(layout);
            return repeated && variant !== "" ? layout + " " + variant : layout;
        });
    }

    Component.onCompleted: {
        refresh();
        probeCapsLeds();
    }

    Process {
        id: query
        property bool startedSuccessfully: false
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector { id: devicesOutput }
        onStarted: startedSuccessfully = true
        onRunningChanged: {
            if (!running && !startedSuccessfully)
                root.capsLock = false;
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0 || exitStatus !== 0) {
                root.capsLock = false;
                return;
            }
            try {
                var keyboards = JSON.parse(devicesOutput.text).keyboards;
                if (!Array.isArray(keyboards) || keyboards.some(entry => !entry || typeof entry !== "object" || Array.isArray(entry)))
                    throw new Error("Invalid keyboards array");
                var keyboard = keyboards.find(entry => entry.main === true) || keyboards[0];
                if (keyboard && (typeof keyboard.name !== "string" || typeof keyboard.layout !== "string"
                    || !Number.isInteger(keyboard.active_layout_index)
                    || (keyboard.variant !== undefined && typeof keyboard.variant !== "string")
                    || (keyboard.active_keymap !== undefined && typeof keyboard.active_keymap !== "string")))
                    throw new Error("Invalid keyboard layout");

                var previousDevice = root.device;
                var previousCode = root.code;
                var previousKeymap = root.keymap;
                var nextDevice = keyboard ? keyboard.name : "";
                var nextCodes = keyboard && keyboard.layout ? root.shortCodes(keyboard.layout, keyboard.variant || "") : [];
                var nextIndex = keyboard ? keyboard.active_layout_index : 0;
                var nextKeymap = keyboard ? keyboard.active_keymap || "" : "";
                var nextCaps = keyboards.some(entry => entry.capsLock === true);

                if (root.device !== nextDevice)
                    root.device = nextDevice;
                if (!root.arraysEqual(root.codes, nextCodes))
                    root.codes = nextCodes;
                if (root.index !== nextIndex)
                    root.index = nextIndex;
                if (root.keymap !== nextKeymap)
                    root.keymap = nextKeymap;
                if (root.capsLock !== nextCaps)
                    root.capsLock = nextCaps;
                if (root.device === previousDevice && previousCode && root.code
                    && (root.code !== previousCode || root.keymap !== previousKeymap))
                    root.switched(root.code, root.keymap);
            } catch (e) {
                root.capsLock = false;
            }
        }
    }

    Process {
        id: ledProbe
        command: ["sh", "-c", 'for f in /sys/class/leds/*::capslock/brightness; do [ -r "$f" ] && printf "%s\\n" "$f"; done']
        stdout: StdioCollector {
            onStreamFinished: {
                var found = text.trim() === "" ? [] : text.trim().split("\n");
                if (!root.arraysEqual(root.capsLedPaths, found))
                    root.capsLedPaths = found;
                root.ledsProbed = true;
            }
        }
        onExited: root.ledsProbed = true
    }

    Instantiator {
        id: ledViews
        model: root.capsLedPaths
        delegate: FileView {
            required property string modelData
            property bool capsOn: false
            path: modelData
            printErrors: false
            onLoaded: {
                capsOn = parseInt(text().trim(), 10) > 0;
                root.updateCapsFromLeds();
            }
            onLoadFailed: {
                // Hot-unplugged keyboard LED: re-discover sysfs LEDs.
                capsOn = false;
                root.updateCapsFromLeds();
                root.probeCapsLeds();
            }
        }
    }

    Process {
        id: switcher
    }

    // Poll Caps Lock: zero-fork FileView reads when sysfs LEDs exist, falling
    // back to hyprctl devices -j only when no kernel LED entries are present.
    Timer {
        running: root.available && root.ledsProbed
        repeat: true
        interval: 1000
        onTriggered: {
            if (root.useSysfsCaps)
                root.pollCapsLeds();
            else
                root.refresh();
        }
    }

    // Periodically re-check for newly plugged USB/Bluetooth keyboard LEDs.
    Timer {
        running: root.available
        repeat: true
        interval: 30000
        onTriggered: root.probeCapsLeds()
    }

    // Each keyboard device sends its own event; refresh once per burst.
    Timer {
        id: debounce
        interval: 80
        onTriggered: {
            if (query.running)
                restart();
            else
                root.refresh();
        }
    }

    Connections {
        target: root.available ? Hyprland : null
        function onRawEvent(event) {
            if (event.name === "activelayout" || event.name === "configreloaded") {
                debounce.restart();
                if (event.name === "configreloaded")
                    root.probeCapsLeds();
            }
        }
    }
}

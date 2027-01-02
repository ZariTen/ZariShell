pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import qs

// Central UI coordination singleton: active modal panel, focus-release guard, media player, and status glyphs.
Singleton {
    id: root

    // -- Public state -------------------------------------------------------
    property string panel: ""
    property bool polkitActive: false
    readonly property bool modalOpen: panel !== "" || polkitActive
    // Suppresses input on non-focusable top layers (bar, toasts) while a modal
    // panel is open and briefly as it releases keyboard focus, so Hyprland's
    // refocusLastWindow() does not hit them and snap back to the workspace
    // where the panel was first opened.
    property bool modalInputGuard: false
    property string quickSettingsPage: "main" // "main" | "wifi" | "bluetooth" | "sound"
    property string settingsSection: "appearance"   // open page of the settings panel
    property real trayAnchorX: -1
    property real trayAnchorY: -1
    property var trayScreen: null
    property var chosenPlayer: null                 // media player picked in the media panel

    readonly property var player: {
        var players = Mpris.players.values;
        if (chosenPlayer && players.indexOf(chosenPlayer) !== -1)
            return chosenPlayer;
        for (var i = 0; i < players.length; i++) {
            if (players[i].isPlaying)
                return players[i];
        }
        return players.length > 0 ? players[0] : null;
    }

    onModalOpenChanged: {
        if (modalOpen) {
            modalGuardTimer.stop();
            modalInputGuard = true;
        } else if (modalInputGuard) {
            modalGuardTimer.restart();
        }
    }

    // -- Signals ------------------------------------------------------------
    signal lockRequested

    // -- Helper functions ---------------------------------------------------
    function toggle(panelName) {
        // Keep the public `panel toggle sound` shortcut working.
        if (panelName === "sound") {
            if (panel === "quicksettings" && quickSettingsPage === "sound") {
                close();
            } else {
                quickSettingsPage = "sound";
                panel = "quicksettings";
            }
            return;
        }
        if (panelName === "quicksettings" && panel !== panelName)
            quickSettingsPage = "main";
        panel = panel === panelName ? "" : panelName;
    }

    function close() {
        panel = "";
    }

    function isFocusedScreen(screen) {
        if (!screen)
            return false;
        var focusedMonitor = Hyprland.focusedMonitor;
        if (focusedMonitor === null)
            return screen === Quickshell.screens[0];
        return screen.name === focusedMonitor.name;
    }

    function focusedScreen() {
        var screens = Quickshell.screens;
        var focusedMonitor = Hyprland.focusedMonitor;
        for (var i = 0; focusedMonitor && i < screens.length; i++) {
            if (screens[i].name === focusedMonitor.name)
                return screens[i];
        }
        return screens[0];
    }

    // Collapse line breaks and repeated whitespace so external MPRIS metadata
    // renders cleanly on one line and cannot defeat Text.ElideRight.
    function mediaText(value) {
        if (typeof value !== "string")
            return "";
        return value.replace(/[\r\n\u0085\u2028\u2029\s]+/g, " ").trim();
    }

    function mediaTitle(mediaPlayer) {
        if (!mediaPlayer)
            return "";
        return mediaText(mediaPlayer.trackTitle) || mediaText(mediaPlayer.identity);
    }

    function volumeGlyph(volumeLevel, isMuted) {
        if (isMuted || volumeLevel <= 0)
            return Icons.volumeOff;
        if (volumeLevel < 0.34)
            return Icons.volumeLow;
        if (volumeLevel < 0.67)
            return Icons.volumeMedium;
        return Icons.volumeHigh;
    }

    // volumeGlyph for a Pipewire sink (muted when it has no audio node).
    function sinkGlyph(sink) {
        var audio = sink ? sink.audio : null;
        return volumeGlyph(audio ? audio.volume : 0, !audio || audio.muted);
    }

    // Wi-Fi strength glyph for a 0..1 signal.
    function wifiGlyph(signalStrength) {
        if (signalStrength < 0.25)
            return Icons.wifiStrength1;
        if (signalStrength < 0.5)
            return Icons.wifiStrength2;
        if (signalStrength < 0.75)
            return Icons.wifiStrength3;
        return Icons.wifiStrength4;
    }

    // Battery glyph in tenths for a 0..1 charge level.
    function batteryGlyph(chargeLevel) {
        var decile = Math.floor(chargeLevel * 10);
        if (decile >= 10)
            return Icons.batteryFull;
        if (decile < 1)
            return Icons.batteryOutline;
        return Icons.battery10 + decile - 1;
    }

    // -- Background objects -------------------------------------------------
    Timer {
        id: modalGuardTimer
        interval: 100
        onTriggered: {
            if (!root.modalOpen)
                root.modalInputGuard = false;
        }
    }
}

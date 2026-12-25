pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// NetworkManager Wi-Fi backend driven by nmcli: discovers adapters, saved
// profiles, and nearby networks, connects/disconnects, and toggles the radio.
// Every nmcli call gets argv entries (no shell) with LC_ALL=C.
Singleton {
    id: service

    // -- Public status and state --------------------------------------------
    property bool radioOn: false
    property bool radioKnown: false
    property string device: ""         // wifi interface, "" when there is none
    property string wired: ""          // connected ethernet profile, if any
    property string activeSsid: ""
    property int activeSignal: 0
    property var networks: []
    property var held: null            // list received while typing a password
    property var saved: []             // UUID, SSID and optional interface per profile
    property string profilesState: "unknown"
    property var profileQueue: []
    property var pendingProfiles: []
    property bool scanning: false
    property string connecting: ""     // SSID being connected
    property string askSsid: ""        // SSID whose password field is open
    property string error: ""
    property bool wantRescan: false
    property int deviceGeneration: 0
    property bool probingDevices: false
    property bool listBusy: false
    property bool radioToggleRunning: false

    readonly property bool hasDevice: device !== ""
    readonly property var sorted: WifiLogic.sortNetworks(networks, saved, device)

    onAskSsidChanged: if (askSsid === "" && held !== null) {
        networks = held;
        held = null;
    }

    // -- Public API ---------------------------------------------------------
    function isSaved(ssid) {
        return savedProfile(ssid) !== null;
    }

    function savedProfile(ssid) {
        return WifiLogic.savedProfile(saved, ssid, device);
    }

    function profilesAvailable() {
        if (profilesState === "ready")
            return true;
        error = profilesState === "failed"
                ? qsTr("Couldn't load saved Wi-Fi profiles. Reopen Wi-Fi to retry, or use nm-connection-editor.")
                : qsTr("Saved Wi-Fi profiles are still loading. Try again shortly.");
        return false;
    }

    function refreshProfiles() {
        if (profilesState === "loading" || connectProcess.running || connecting !== "")
            return;
        profilesState = "loading";
        pendingProfiles = [];
        profileQueue = [];
        savedQuery.output = "";
        savedQuery.running = true;
    }

    function nextProfile() {
        if (profileQueue.length === 0) {
            saved = pendingProfiles;
            pendingProfiles = [];
            profilesState = "ready";
            return;
        }
        profileQuery.uuid = profileQueue[0];
        profileQueue = profileQueue.slice(1);
        profileQuery.output = "";
        profileQuery.running = true;
    }

    // Radio state, device, saved profiles and the cached scan; optionally
    // followed by a fresh scan. Pass includeProfiles=false to skip the per-UUID
    // saved profile queries when only the status tile is visible.
    function refresh(rescan, includeProfiles) {
        wantRescan = rescan;
        probingDevices = true;
        radioQuery.running = true;
        if (includeProfiles !== false)
            refreshProfiles();
    }

    function scan(mode) {
        if (listQuery.running || !radioOn || device === "")
            return;
        scanning = mode !== "no";
        listBusy = true;
        listQuery.mode = mode;
        listQuery.deviceName = device;
        listQuery.generation = deviceGeneration;
        listQuery.running = true;
    }

    function parseDevices(text) {
        var parsed = WifiLogic.parseDevices(text, Settings.get("wifiDevice", ""), device);
        if (device !== parsed.device) {
            deviceGeneration++;
            device = parsed.device;
            held = null;
            askSsid = "";
            networks = [];
            activeSsid = "";
            activeSignal = 0;
            connecting = "";
            error = "";
            scanning = false;
        }
        wired = parsed.wired;
        scan("no");
    }

    function parseList(text) {
        if (!radioOn || device === "" || listQuery.generation !== deviceGeneration)
            return;
        if (text.trim() === "" && listQuery.mode !== "no")
            return;
        var parsed = WifiLogic.parseList(text);
        activeSsid = parsed.activeSsid;
        activeSignal = parsed.activeSignal;
        // Don't rebuild rows under a half-typed password.
        if (askSsid !== "")
            held = parsed.networks;
        else
            networks = parsed.networks;
    }

    function setRadio() {
        if (radioToggle.running)
            return;
        var nextRadioState = !radioOn;
        radioToggle.command = ["nmcli", "radio", "wifi", nextRadioState ? "on" : "off"];
        radioOn = nextRadioState;
        radioKnown = true;
        if (!nextRadioState) {
            networks = [];
            activeSsid = "";
            askSsid = "";
            connecting = "";
        }
        error = "";
        radioToggleRunning = true;
        radioToggle.running = true;
    }

    function connectTo(networkEntry, password) {
        if (device === "" || connectProcess.running || connecting !== "")
            return;
        if (!profilesAvailable())
            return;
        var profile = savedProfile(networkEntry.ssid);
        var knownSsid = saved.some(entry => entry.ssid === networkEntry.ssid);
        if (knownSsid && (!profile || password !== "")) {
            error = qsTr("Edit this network's saved profile and credentials in nm-connection-editor, then try again.");
            askSsid = "";
            return;
        }
        if (!profile && networkEntry.ssid.charAt(0) === "-") {
            error = qsTr("Can't connect to a network whose name starts with \"-\".");
            return;
        }
        var cmd = profile
                ? ["nmcli", "connection", "up", "uuid", profile.uuid, "ifname", device]
                : ["nmcli", "dev", "wifi", "connect", networkEntry.ssid, "ifname", device];
        if (password !== "")
            cmd.push("password", password);
        finishTimer.stop();
        error = "";
        connectProcess.errText = "";
        connectProcess.networkEntry = networkEntry;
        connectProcess.generation = deviceGeneration;
        connecting = networkEntry.ssid;
        askSsid = "";
        connectProcess.command = cmd;
        connectProcess.running = true;
        connectGuard.restart();
    }

    function activate(networkEntry) {
        if (connecting !== "" || networkEntry.inUse)
            return;
        if (!profilesAvailable())
            return;
        if (askSsid === networkEntry.ssid) {
            askSsid = "";
        } else if (!networkEntry.secured || saved.some(profile => profile.ssid === networkEntry.ssid)) {
            connectTo(networkEntry, "");
        } else if (networkEntry.enterprise) {
            error = qsTr("Enterprise (802.1X) networks need a saved profile (nm-connection-editor).");
        } else {
            error = "";
            askSsid = networkEntry.ssid;
        }
    }

    function disconnect() {
        if (device === "" || disconnectProcess.running)
            return;
        disconnectProcess.command = ["nmcli", "dev", "disconnect", device];
        disconnectProcess.running = true;
    }

    function finishConnect() {
        if (connectProcess.generation !== deviceGeneration)
            return;
        connectGuard.stop();
        var networkEntry = connectProcess.networkEntry;
        var stderrText = connectProcess.errText;
        connecting = "";
        if (connectProcess.code === 0) {
            error = "";
            refresh(false);
            return;
        }
        var formatted = WifiLogic.formatConnectError(stderrText, networkEntry, text => qsTr(text));
        error = formatted.error;
        if (formatted.clearAsk)
            askSsid = "";
        refresh(false);
    }

    // -- Background timers and nmcli processes ------------------------------
    Timer {
        id: afterEnable
        interval: 1800
        onTriggered: service.refresh(true)
    }

    Timer {
        // Never leave the row spinning if nmcli hangs.
        id: connectGuard
        interval: 60000
        onTriggered: service.connecting = ""
    }

    Timer {
        // stderr is read on its own stream; give it a moment after exit.
        id: finishTimer
        interval: 250
        onTriggered: service.finishConnect()
    }

    // "enabled" / "disabled"
    Process {
        id: radioQuery
        command: ["nmcli", "-t", "-f", "WIFI", "g"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: {
                service.radioOn = text.trim() === "enabled";
                service.radioKnown = true;
                if (!service.radioOn) {
                    service.networks = [];
                    service.activeSsid = "";
                }
                devQuery.running = true;
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                service.probingDevices = false;
        }
    }

    // DEVICE:TYPE:STATE:CONNECTION per interface
    Process {
        id: devQuery
        command: ["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "dev"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: service.parseDevices(text)
        }
        onExited: service.probingDevices = false
    }

    // Build a complete snapshot before replacing the published profile cache.
    Process {
        id: savedQuery
        property string output: ""
        command: ["nmcli", "-t", "-f", "UUID,TYPE", "connection", "show"]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: savedQuery.output = text
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                service.profilesState = "failed";
                return;
            }
            var parsed = WifiLogic.parseProfileUuids(output);
            if (!parsed.valid) {
                service.profilesState = "failed";
                return;
            }
            service.profileQueue = parsed.uuids;
            Qt.callLater(service.nextProfile);
        }
    }

    Process {
        id: profileQuery
        property string uuid: ""
        property string output: ""
        command: ["nmcli", "-t", "-f", "connection.uuid,connection.interface-name,802-11-wireless.ssid", "connection", "show", "uuid", uuid]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: profileQuery.output = text
        }
        onExited: (exitCode, exitStatus) => {
            var profile = exitCode === 0 ? WifiLogic.parseProfile(output, uuid) : null;
            if (profile === null) {
                service.profilesState = "failed";
                return;
            }
            service.pendingProfiles.push(profile);
            Qt.callLater(service.nextProfile);
        }
    }

    // IN-USE:SSID:SIGNAL:SECURITY per access point
    Process {
        id: listQuery

        property string mode: "no"
        property string deviceName: ""
        property int generation: 0

        command: ["nmcli", "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list", "ifname", deviceName, "--rescan", mode]
        environment: ({ LC_ALL: "C" })
        stdout: StdioCollector {
            onStreamFinished: service.parseList(text)
        }
        onExited: (exitCode, exitStatus) => {
            service.scanning = false;
            service.listBusy = false;
            if (generation !== service.deviceGeneration)
                Qt.callLater(service.scan, "no");
            else if (exitCode !== 0 && mode !== "no")
                Qt.callLater(service.scan, "no");   // forced rescan refused: show the cached list instead
            else if (mode === "no" && service.wantRescan) {
                service.wantRescan = false;
                Qt.callLater(service.scan, "auto");
            }
        }
    }

    Process {
        id: radioToggle
        environment: ({ LC_ALL: "C" })
        onExited: {
            service.radioToggleRunning = false;
            if (service.radioOn)
                afterEnable.restart();
            else
                service.refresh(false);
        }
    }

    Process {
        id: connectProcess

        property var networkEntry: null
        property int generation: 0
        property int code: 0
        property string errText: ""

        environment: ({ LC_ALL: "C" })
        stderr: StdioCollector {
            onStreamFinished: connectProcess.errText = text
        }
        onExited: (exitCode, exitStatus) => {
            connectProcess.code = exitCode;
            finishTimer.restart();
        }
    }

    Process {
        id: disconnectProcess
        environment: ({ LC_ALL: "C" })
        onExited: service.refresh(false)
    }
}

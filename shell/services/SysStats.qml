pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// System stats. CPU/RAM polled zero-fork via FileView (every 3s, 2s while the
// panel is open); CPU temp via FileView and GPU/disks only while sysmon is open.
Singleton {
    id: root

    // -- Public properties --------------------------------------------------
    readonly property bool detailed: ShellState.panel === "sysmon"
    readonly property bool pollCpuTemp: detailed && Settings.sysmonShowCpu && Settings.sysmonShowTemperatures
    readonly property bool pollGpus: detailed && Settings.sysmonShowGpu
    readonly property bool pollDisks: detailed && Settings.sysmonShowDisks
    property real cpu: 0          // 0..1
    property real mem: 0          // 0..1
    property real memUsedGb: 0
    property real memTotalGb: 0
    property real cpuTemp: -1     // deg C, -1 = unknown
    // [{ vendor, state, name, busy, temp, memUsed, memTotal, freq, maxFreq }]
    // busy 0..1, temp in C, mem in bytes, freq in MHz; -1 = unknown.
    property var gpus: []
    property var disks: []        // [{ mount, used, size }]

    // -- Internal state -----------------------------------------------------
    readonly property string sysstatsScriptPath: Quickshell.shellDir + "/scripts/sysstats.sh"
    readonly property string gpustatScriptPath: Quickshell.shellDir + "/scripts/gpustat.sh"
    property var previousCpuSample: null
    property string cpuTempPath: ""
    property bool cpuTempProbed: false
    property bool gpuNamesCached: false

    // -- Helper functions ---------------------------------------------------
    function updateCpuStat(statText) {
        var parsed = SysStatsLogic.parseCpuStat(statText, previousCpuSample);
        if (parsed.cpu !== null)
            cpu = parsed.cpu;
        previousCpuSample = parsed.sample;
    }

    function updateMeminfo(meminfoText) {
        var parsed = SysStatsLogic.parseMeminfo(meminfoText);
        if (parsed.mem !== null) {
            mem = parsed.mem;
            memUsedGb = parsed.memUsedGb;
            memTotalGb = parsed.memTotalGb;
        }
    }

    function parseBasicStats(outputText) {
        var parsed = SysStatsLogic.parseBasicStats(outputText, previousCpuSample);
        if (parsed.cpu !== null)
            cpu = parsed.cpu;
        previousCpuSample = parsed.sample;
        if (parsed.mem !== null) {
            mem = parsed.mem;
            memUsedGb = parsed.memUsedGb;
            memTotalGb = parsed.memTotalGb;
        }
    }

    function parseExtraStats(outputText) {
        var parsed = SysStatsLogic.parseExtraStats(outputText);
        if (parsed.cpuTemp >= 0 || cpuTempPath === "")
            cpuTemp = parsed.cpuTemp;
        disks = parsed.disks;
    }

    function parseGpuStats(outputText) {
        var parsed = SysStatsLogic.parseGpuStats(outputText);
        if (gpuStatsProcess.skippedNames) {
            var merged = SysStatsLogic.mergeCachedGpuNames(parsed, gpus);
            gpus = merged.gpus;
            if (merged.needsLookup) {
                gpuNamesCached = false;
                gpuStatsProcess.needsNameRefresh = true;
            }
        } else {
            gpus = parsed;
            gpuNamesCached = true;
        }
    }

    function refreshBasic() {
        procStatFile.reload();
        procMeminfoFile.reload();
    }

    function refreshCpuTemp() {
        if (cpuTempPath !== "")
            cpuTempFile.reload();
        else if (!cpuTempProbed && !hwmonProbeProcess.running)
            hwmonProbeProcess.running = true;
    }

    function refreshGpus() {
        if (gpuStatsProcess.running)
            return;
        gpuStatsProcess.skippedNames = gpuNamesCached;
        gpuStatsProcess.command = gpuNamesCached
            ? ["sh", root.gpustatScriptPath, "--no-names"]
            : ["sh", root.gpustatScriptPath];
        gpuStatsProcess.running = true;
    }

    function refreshDisks() {
        if (!extraStatsProcess.running)
            extraStatsProcess.running = true;
    }

    onPollCpuTempChanged: if (pollCpuTemp) refreshCpuTemp()
    onPollGpusChanged: if (pollGpus) refreshGpus()
    onPollDisksChanged: if (pollDisks) refreshDisks()
    Component.onCompleted: if (pollDisks) refreshDisks()

    // -- Background objects -------------------------------------------------
    Timer {
        running: true
        interval: root.detailed ? 2000 : 3000
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            root.refreshBasic();
            if (root.pollCpuTemp)
                root.refreshCpuTemp();
            if (root.pollGpus)
                root.refreshGpus();
        }
    }

    // Disk mounts & capacity change slowly; poll every 15s while sysmon is open.
    Timer {
        running: root.pollDisks
        interval: 15000
        repeat: true
        onTriggered: root.refreshDisks()
    }

    Connections {
        target: Settings
        function onDiskMountsChanged() {
            if (root.pollDisks)
                root.refreshDisks();
        }
    }

    FileView {
        id: procStatFile
        path: "/proc/stat"
        printErrors: false
        onLoaded: root.updateCpuStat(text())
    }

    FileView {
        id: procMeminfoFile
        path: "/proc/meminfo"
        printErrors: false
        onLoaded: root.updateMeminfo(text())
    }

    FileView {
        id: cpuTempFile
        path: root.cpuTempPath
        printErrors: false
        onLoaded: root.cpuTemp = SysStatsLogic.parseCpuTemp(text())
    }

    Process {
        id: hwmonProbeProcess
        command: ["sh", root.sysstatsScriptPath, "hwmon"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.cpuTempProbed = true;
                var resolved = text.trim();
                if (resolved !== "") {
                    root.cpuTempPath = resolved;
                    cpuTempFile.reload();
                }
            }
        }
        onExited: root.cpuTempProbed = true
    }

    Process {
        id: extraStatsProcess
        command: SysStatsLogic.extraStatsCommand(root.sysstatsScriptPath, Settings.diskMounts)
        stdout: StdioCollector {
            onStreamFinished: root.parseExtraStats(text)
        }
    }

    Process {
        id: gpuStatsProcess
        property bool skippedNames: false
        property bool needsNameRefresh: false
        command: ["sh", root.gpustatScriptPath]
        stdout: StdioCollector {
            onStreamFinished: root.parseGpuStats(text)
        }
        onExited: {
            if (needsNameRefresh) {
                needsNameRefresh = false;
                root.refreshGpus();
            }
        }
    }
}

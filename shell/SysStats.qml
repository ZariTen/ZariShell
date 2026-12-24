pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "SysStatsLogic.js" as SysStatsLogic

// System stats. CPU/RAM always (every 3s, 2s while the panel is open);
// GPU/temps/disks only while the system monitor panel is open.
Singleton {
    id: root

    // -- Public properties --------------------------------------------------
    readonly property bool detailed: ShellState.panel === "sysmon"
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

    // -- Helper functions ---------------------------------------------------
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
        cpuTemp = parsed.cpuTemp;
        disks = parsed.disks;
    }

    function parseGpuStats(outputText) {
        gpus = SysStatsLogic.parseGpuStats(outputText);
    }

    onDetailedChanged: if (detailed) {
        extraStatsProcess.running = true;
        gpuStatsProcess.running = true;
    }

    // -- Background objects -------------------------------------------------
    Timer {
        running: true
        interval: root.detailed ? 2000 : 3000
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            basicStatsProcess.running = true;
            if (root.detailed) {
                extraStatsProcess.running = true;
                gpuStatsProcess.running = true;
            }
        }
    }

    Process {
        id: basicStatsProcess
        command: ["sh", root.sysstatsScriptPath, "basic"]
        stdout: StdioCollector {
            onStreamFinished: root.parseBasicStats(text)
        }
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
        command: ["sh", root.gpustatScriptPath]
        stdout: StdioCollector {
            onStreamFinished: root.parseGpuStats(text)
        }
    }
}

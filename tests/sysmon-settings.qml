import QtQuick
import Quickshell
import "TestHelpers.js" as T

ShellRoot {
    id: root

    SysMon { id: sysmon }
    SettingsPanel { id: settingsPanel }

    Timer {
        interval: 200
        running: true
        onTriggered: {
            try {
                Settings.set("reduceMotion", true);

                // Defaults must enable every expanded System Monitor item.
                T.check(Settings.sysmonShowCpu, "sysmonShowCpu must default to true");
                T.check(Settings.sysmonShowMemory, "sysmonShowMemory must default to true");
                T.check(Settings.sysmonShowGpu, "sysmonShowGpu must default to true");
                T.check(Settings.sysmonShowGpuMemory, "sysmonShowGpuMemory must default to true");
                T.check(Settings.sysmonShowDisks, "sysmonShowDisks must default to true");
                T.check(Settings.sysmonShowTemperatures, "sysmonShowTemperatures must default to true");

                // SettingsPanel must expose the new System monitor section.
                var section = settingsPanel.sections.find(s => s.id === "sysmon");
                T.check(section !== undefined, "SettingsPanel must include sysmon section");
                var keys = section.rows.map(r => r.key);
                ["sysmonShowCpu", "sysmonShowMemory", "sysmonShowGpu", "sysmonShowGpuMemory", "sysmonShowDisks", "sysmonShowTemperatures"].forEach(key => {
                    T.check(keys.indexOf(key) >= 0, "Missing Settings row for " + key);
                });

                // Populate telemetry and open SysMon.
                SysStats.cpu = 0.42;
                SysStats.cpuTemp = 58;
                SysStats.mem = 0.5;
                SysStats.memUsedGb = 8;
                SysStats.memTotalGb = 16;
                SysStats.gpus = [{
                    vendor: "amd",
                    state: "active",
                    name: "Test GPU",
                    busy: 0.35,
                    temp: 52,
                    memUsed: 2147483648,
                    memTotal: 8589934592,
                    freq: 1200,
                    maxFreq: 2400
                }];
                SysStats.disks = [{
                    mount: "/",
                    size: 500000000000,
                    used: 100000000000
                }];
                ShellState.panel = "sysmon";

                var win = sysmon.window;
                var cpu = T.findByName(win, "sysmonCpu");
                var mem = T.findByName(win, "sysmonMemory");
                var gpu = T.findByName(win, "sysmonGpu");
                var vram = T.findByName(win, "sysmonGpuMemory");
                var divider = T.findByName(win, "sysmonDiskDivider");
                var disk = T.findByName(win, "sysmonDisk");
                var empty = T.findByName(win, "sysmonEmpty");

                T.check(cpu && cpu.visible, "CPU row must be visible by default");
                T.check(cpu.detail.indexOf("\u00b0C") >= 0, "CPU temperature must show by default");
                T.check(mem && mem.visible, "Memory row must be visible by default");
                T.check(gpu && gpu.visible, "GPU row must be visible by default");
                T.check(gpu.detail.indexOf("\u00b0C") >= 0, "GPU temperature must show by default");
                T.check(vram && vram.visible, "Video memory row must be visible by default");
                T.check(divider && divider.visible, "Disk divider must be visible with primary rows and disks");
                T.check(disk && disk.visible, "Disk row must be visible by default");
                T.check(empty && !empty.visible, "Empty state must stay hidden when sections are visible");
                T.check(SysStats.pollCpuTemp && SysStats.pollGpus && SysStats.pollDisks, "SysStats must poll enabled sections while open");

                // Disable temperatures only.
                Settings.set("sysmonShowTemperatures", false);
                T.check(cpu.visible && cpu.detail.indexOf("\u00b0C") < 0, "CPU temperature must hide when disabled");
                T.check(gpu.visible && gpu.detail.indexOf("\u00b0C") < 0, "GPU temperature must hide when disabled");
                T.check(!SysStats.pollCpuTemp, "SysStats must skip CPU temperature polling when temperatures are disabled");

                // Disable Video memory only.
                Settings.set("sysmonShowGpuMemory", false);
                T.check(gpu.visible, "GPU row must stay visible when only Video memory is disabled");
                T.check(!vram.visible, "Video memory row must hide when disabled");

                // Disable GPU (hides GPU & VRAM and stops GPU polling).
                Settings.set("sysmonShowGpu", false);
                T.check(T.findByName(win, "sysmonGpu") === null, "GPU row must be removed when GPU is disabled");
                T.check(T.findByName(win, "sysmonGpuMemory") === null, "VRAM row must be removed when GPU is disabled");
                T.check(!SysStats.pollGpus, "SysStats must skip GPU polling when GPU is disabled");
                var vramRow = settingsPanel.sections.find(s => s.id === "sysmon").rows.find(r => r.key === "sysmonShowGpuMemory");
                T.check(vramRow.available === false, "Video memory toggle must hide in Settings when GPU is disabled");

                // Disable CPU & Memory (only Disks remain -> disk divider must hide).
                Settings.set("sysmonShowCpu", false);
                Settings.set("sysmonShowMemory", false);
                T.check(!cpu.visible && !mem.visible, "CPU and Memory rows must hide when disabled");
                T.check(!divider.visible, "Disk divider must hide when no primary sections remain above it");
                T.check(T.findByName(win, "sysmonDisk") !== null, "Disk row must remain visible");
                T.check(!empty.visible, "Empty state must stay hidden while Disks are enabled");
                var tempRow = settingsPanel.sections.find(s => s.id === "sysmon").rows.find(r => r.key === "sysmonShowTemperatures");
                T.check(tempRow.available === false, "Temperatures toggle must hide when both CPU and GPU are disabled");

                // Disable Disks too -> empty state must appear and disk polling stops.
                Settings.set("sysmonShowDisks", false);
                T.check(T.findByName(win, "sysmonDisk") === null, "Disk rows must be removed when disabled");
                T.check(!SysStats.pollDisks, "SysStats must skip disk polling when disks are disabled");
                T.check(empty.visible, "Empty state must show when all System Monitor sections are disabled");

                // Resetting the section must restore everything.
                Settings.resetKeys(settingsPanel.sectionKeys(section));
                T.check(cpu.visible && mem.visible && divider.visible && !empty.visible, "Resetting sysmon settings must restore all rows");
                T.check(T.findByName(win, "sysmonGpu") !== null && T.findByName(win, "sysmonDisk") !== null, "Resetting sysmon settings must restore GPU and disk rows");
                T.check(SysStats.pollCpuTemp && SysStats.pollGpus && SysStats.pollDisks, "Resetting sysmon settings must re-enable polling");

                // Open Settings directly on the sysmon section to verify UI rendering with zero warnings.
                ShellState.settingsSection = "sysmon";
                ShellState.panel = "settings";
                T.check(settingsPanel.currentSection.id === "sysmon", "SettingsPanel must navigate to sysmon section");

                ShellState.close();
                console.log("PASS QML regression tests: system monitor settings");
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }
}

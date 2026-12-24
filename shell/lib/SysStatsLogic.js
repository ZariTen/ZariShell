.pragma library

// Pure parsing and command builders for SysStats.qml.

function parseBasicStats(outputText, previousCpuSample) {
    var lines = outputText.trim().split("\n");
    var cpuFields = lines[0].trim().split(/\s+/).slice(1).map(Number);
    var idleTicks = cpuFields[3] + (cpuFields[4] || 0);
    var totalTicks = cpuFields.reduce((sum, ticks) => sum + ticks, 0);

    var cpu = null;
    if (previousCpuSample) {
        var deltaTotal = totalTicks - previousCpuSample.total;
        var deltaIdle = idleTicks - previousCpuSample.idle;
        if (deltaTotal > 0)
            cpu = Math.max(0, Math.min(1, 1 - deltaIdle / deltaTotal));
    }
    var sample = { idle: idleTicks, total: totalTicks };

    var memTotalKb = 0;
    var memAvailableKb = 0;
    lines.slice(1).forEach(line => {
        var match = /^(\w+):\s+(\d+)/.exec(line);
        if (!match)
            return;
        if (match[1] === "MemTotal")
            memTotalKb = Number(match[2]);
        else if (match[1] === "MemAvailable")
            memAvailableKb = Number(match[2]);
    });

    var mem = null;
    var memUsedGb = null;
    var memTotalGb = null;
    if (memTotalKb > 0) {
        var memUsedKb = memTotalKb - memAvailableKb;
        mem = memUsedKb / memTotalKb;
        memUsedGb = memUsedKb / 1048576;
        memTotalGb = memTotalKb / 1048576;
    }
    return { cpu: cpu, sample: sample, mem: mem, memUsedGb: memUsedGb, memTotalGb: memTotalGb };
}

function parseExtraStats(outputText) {
    var sections = outputText.split("---\n");
    var rawTempMilliC = parseInt((sections[0] || "").trim());
    var cpuTemp = isNaN(rawTempMilliC) ? -1 : rawTempMilliC / 1000;

    var seenMounts = {};
    var parsedDisks = [];
    (sections[1] || "").trim().split("\n").forEach(line => {
        var fields = /^(\/.*?)\s+(\d+)\s+(\d+)$/.exec(line.trim());
        if (fields && !seenMounts[fields[1]]) {
            seenMounts[fields[1]] = true;
            parsedDisks.push({
                mount: fields[1],
                size: Number(fields[2]),
                used: Number(fields[3])
            });
        }
    });
    return { cpuTemp: cpuTemp, disks: parsedDisks };
}

function parseGpuStats(outputText) {
    var parsedGpus = [];
    outputText.trim().split("\n").forEach(line => {
        var fields = line.split("\t");
        if (fields.length < 9)
            return;
        var busyPercent = Number(fields[2]);
        parsedGpus.push({
            vendor: fields[0],
            state: fields[1],
            busy: busyPercent >= 0 ? Math.min(1, busyPercent / 100) : -1,
            temp: Number(fields[3]),
            memUsed: Number(fields[4]),
            memTotal: Number(fields[5]),
            freq: Number(fields[6]),
            maxFreq: Number(fields[7]),
            name: fields.slice(8).join(" ")
        });
    });
    return parsedGpus;
}

function extraStatsCommand(scriptPath, diskMounts) {
    return ["sh", scriptPath, "extra"].concat(diskMounts);
}

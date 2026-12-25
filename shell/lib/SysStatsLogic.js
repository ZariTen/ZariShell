.pragma library

// Pure parsing and command builders for SysStats.qml.

function parseCpuStat(statText, previousCpuSample) {
    if (!statText)
        return { cpu: null, sample: previousCpuSample };
    var newlineIndex = statText.indexOf("\n");
    var firstLine = (newlineIndex >= 0 ? statText.slice(0, newlineIndex) : statText).trim();
    if (firstLine === "")
        return { cpu: null, sample: previousCpuSample };
    var cpuFields = firstLine.split(/\s+/).slice(1).map(Number);
    var idleTicks = cpuFields[3] + (cpuFields[4] || 0);
    var totalTicks = 0;
    for (var i = 0; i < cpuFields.length; i++)
        totalTicks += cpuFields[i];

    var cpu = null;
    if (previousCpuSample) {
        var deltaTotal = totalTicks - previousCpuSample.total;
        var deltaIdle = idleTicks - previousCpuSample.idle;
        if (deltaTotal > 0)
            cpu = Math.max(0, Math.min(1, 1 - deltaIdle / deltaTotal));
    }
    return { cpu: cpu, sample: { idle: idleTicks, total: totalTicks } };
}

function parseMeminfo(meminfoText) {
    var memTotalKb = 0;
    var memAvailableKb = 0;
    var found = 0;
    var pos = 0;
    var len = meminfoText ? meminfoText.length : 0;
    while (pos < len && found < 2) {
        var end = meminfoText.indexOf("\n", pos);
        if (end < 0)
            end = len;
        var line = meminfoText.slice(pos, end);
        pos = end + 1;
        if (line.indexOf("MemTotal:") === 0) {
            memTotalKb = parseInt(line.slice(9), 10) || 0;
            found++;
        } else if (line.indexOf("MemAvailable:") === 0) {
            memAvailableKb = parseInt(line.slice(13), 10) || 0;
            found++;
        }
    }

    var mem = null;
    var memUsedGb = null;
    var memTotalGb = null;
    if (memTotalKb > 0) {
        var memUsedKb = memTotalKb - memAvailableKb;
        mem = memUsedKb / memTotalKb;
        memUsedGb = memUsedKb / 1048576;
        memTotalGb = memTotalKb / 1048576;
    }
    return { mem: mem, memUsedGb: memUsedGb, memTotalGb: memTotalGb };
}

function parseBasicStats(outputText, previousCpuSample) {
    var trimmed = outputText.trim();
    var newlineIndex = trimmed.indexOf("\n");
    var cpuParsed = parseCpuStat(trimmed, previousCpuSample);
    var memParsed = parseMeminfo(newlineIndex >= 0 ? trimmed.slice(newlineIndex + 1) : "");
    return {
        cpu: cpuParsed.cpu,
        sample: cpuParsed.sample,
        mem: memParsed.mem,
        memUsedGb: memParsed.memUsedGb,
        memTotalGb: memParsed.memTotalGb
    };
}

function parseCpuTemp(tempText) {
    var rawTempMilliC = parseInt((tempText || "").trim(), 10);
    return isNaN(rawTempMilliC) ? -1 : rawTempMilliC / 1000;
}

function parseExtraStats(outputText) {
    var sections = outputText.split("---\n");
    var cpuTemp = parseCpuTemp(sections[0] || "");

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

function mergeCachedGpuNames(parsedGpus, previousGpus) {
    var needsLookup = false;
    var sameLayout = Array.isArray(previousGpus) && previousGpus.length === parsedGpus.length;
    for (var i = 0; i < parsedGpus.length; i++) {
        var entry = parsedGpus[i];
        if (entry.name.indexOf("GPU ") === 0) {
            if (sameLayout && previousGpus[i].vendor === entry.vendor)
                entry.name = previousGpus[i].name;
            else
                needsLookup = true;
        }
    }
    return { gpus: parsedGpus, needsLookup: needsLookup };
}

function extraStatsCommand(scriptPath, diskMounts) {
    return ["sh", scriptPath, "extra"].concat(diskMounts);
}

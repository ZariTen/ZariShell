.pragma library

// Pure nmcli output parsing, saved-profile matching, network sorting,
// and Quick Settings Wi-Fi/Ethernet tile presentation helpers.

// nmcli -t escapes ':' and '\' with a backslash.
function splitTerse(line) {
    var fields = [];
    var currentField = "";
    for (var i = 0; i < line.length; i++) {
        var ch = line.charAt(i);
        if (ch === "\\" && i + 1 < line.length)
            currentField += line.charAt(++i);
        else if (ch === ":") {
            fields.push(currentField);
            currentField = "";
        } else {
            currentField += ch;
        }
    }
    fields.push(currentField);
    return fields;
}

function parseProfileUuids(output) {
    var valid = true;
    var uuids = [];
    output.split("\n").forEach(line => {
        if (line !== "") {
            var fields = splitTerse(line);
            if (fields.length !== 2) {
                valid = false;
            } else if (fields[1] === "802-11-wireless" || fields[1] === "wifi") {
                if (!/^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(fields[0]))
                    valid = false;
                else if (uuids.indexOf(fields[0]) === -1)
                    uuids.push(fields[0]);
            }
        }
    });
    return { valid: valid, uuids: uuids.sort() };
}

function parseProfile(text, uuid) {
    var values = {};
    text.split("\n").forEach(line => {
        var fields = splitTerse(line);
        if (fields.length === 2)
            values[fields[0]] = fields[1];
    });
    if (values["connection.uuid"] !== uuid || values["connection.interface-name"] === undefined
            || !values["802-11-wireless.ssid"])
        return null;
    var ifname = values["connection.interface-name"];
    return { uuid: uuid, ssid: values["802-11-wireless.ssid"], ifname: ifname === "--" ? "" : ifname };
}

function parseDevices(text, preferredDevice, currentDevice) {
    var wifiDevices = [];
    var wiredConnection = "";
    text.split("\n").forEach(line => {
        var fields = splitTerse(line);
        if (fields[1] === "wifi" && fields[0] !== "" && fields[0] !== "--"
                && ["unavailable", "unmanaged", "unknown"].indexOf(fields[2]) === -1) {
            wifiDevices.push({ name: fields[0], connected: fields[2] === "connected" });
        } else if (fields[1] === "ethernet" && fields[2] === "connected" && wiredConnection === "") {
            wiredConnection = fields[3] || fields[0];
        }
    });
    wifiDevices.sort((first, second) => {
        if ((first.name === preferredDevice) !== (second.name === preferredDevice))
            return first.name === preferredDevice ? -1 : 1;
        if (first.connected !== second.connected)
            return first.connected ? -1 : 1;
        if ((first.name === currentDevice) !== (second.name === currentDevice))
            return first.name === currentDevice ? -1 : 1;
        return first.name.localeCompare(second.name);
    });
    return {
        device: wifiDevices.length ? wifiDevices[0].name : "",
        wired: wiredConnection
    };
}

function parseList(text) {
    var bestBySsid = {};
    var connectedSsid = "";
    text.split("\n").forEach(line => {
        if (line === "")
            return;
        var fields = splitTerse(line);
        var ssid = fields[1] || "";
        if (ssid === "")
            return;
        var securityText = fields[3] || "";
        var networkEntry = {
            ssid: ssid,
            signal: parseInt(fields[2]) || 0,
            security: securityText,
            secured: securityText !== "" && securityText !== "--",
            enterprise: securityText.indexOf("802.1X") !== -1,
            inUse: fields[0] === "*"
        };
        if (networkEntry.inUse)
            connectedSsid = ssid;
        var existingEntry = bestBySsid[ssid];
        if (existingEntry) {
            var inUse = existingEntry.inUse || networkEntry.inUse;
            networkEntry = networkEntry.signal >= existingEntry.signal ? networkEntry : existingEntry;
            networkEntry.inUse = inUse;
        }
        bestBySsid[ssid] = networkEntry;
    });
    var networks = Object.keys(bestBySsid).map(ssidKey => bestBySsid[ssidKey]);
    return {
        networks: networks,
        activeSsid: connectedSsid,
        activeSignal: bestBySsid[connectedSsid] ? bestBySsid[connectedSsid].signal : 0
    };
}

function savedProfile(saved, ssid, device) {
    var best = null;
    for (var i = 0; i < saved.length; i++) {
        var profile = saved[i];
        if (profile.ssid !== ssid || (profile.ifname !== "" && profile.ifname !== device))
            continue;
        if (best === null) {
            best = profile;
        } else {
            var profileBound = profile.ifname === device;
            var bestBound = best.ifname === device;
            if (profileBound !== bestBound ? profileBound : profile.uuid.localeCompare(best.uuid) < 0)
                best = profile;
        }
    }
    return best;
}

function sortNetworks(networks, saved, device) {
    var savedSsids = Object.create(null);
    for (var i = 0; i < saved.length; i++) {
        var profile = saved[i];
        if (profile.ifname === "" || profile.ifname === device)
            savedSsids[profile.ssid] = true;
    }
    var list = networks.slice();
    list.sort((firstNet, secondNet) => {
        if (firstNet.inUse !== secondNet.inUse)
            return firstNet.inUse ? -1 : 1;
        var firstSaved = !!savedSsids[firstNet.ssid];
        var secondSaved = !!savedSsids[secondNet.ssid];
        if (firstSaved !== secondSaved)
            return firstSaved ? -1 : 1;
        return secondNet.signal - firstNet.signal || firstNet.ssid.localeCompare(secondNet.ssid);
    });
    return list;
}

function formatConnectError(stderrText, networkEntry, tr) {
    var translate = tr || (text => text);
    var errorLine = stderrText.split("\n").filter(line => line.trim() !== "")[0] || translate("Couldn't connect.");
    errorLine = errorLine.replace(/^Error:\s*/, "").replace(/^Connection activation failed:\s*(\(\d+\)\s*)?/, "");
    if (/secrets were required|no secrets|password/i.test(errorLine) && networkEntry && networkEntry.secured) {
        return {
            error: translate("Wi-Fi credentials need updating. Edit the saved profile in nm-connection-editor, then try again."),
            clearAsk: true
        };
    }
    return { error: errorLine, clearAsk: false };
}

function tileShowsEthernet(wifi) {
    return wifi.wired !== "" && wifi.activeSsid === "" && wifi.connecting === "";
}

function tileIcon(wifi, icons, wifiGlyph) {
    if (tileShowsEthernet(wifi))
        return icons.ethernet;
    if (!wifi.radioOn)
        return icons.wifiOff;
    if (wifi.activeSsid !== "")
        return wifiGlyph(wifi.activeSignal / 100);
    return icons.wifi;
}

function tileLabel(wifi, tr) {
    var translate = tr || (text => text);
    return tileShowsEthernet(wifi) ? translate("Ethernet") : translate("Wi-Fi");
}

function tileSublabel(wifi, tr) {
    var translate = tr || (text => text);
    if (wifi.connecting !== "")
        return translate("Connecting to %1\u2026").arg(wifi.connecting);
    if (wifi.activeSsid !== "")
        return wifi.activeSsid;
    if (tileShowsEthernet(wifi))
        return translate("Connected");
    if (wifi.radioOn)
        return translate("Not connected");
    return translate("Off");
}

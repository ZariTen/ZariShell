.pragma library

// Pure filtering, labeling, and icon-candidate logic for the Quick Settings
// Sound page (output/input devices and per-application playback streams).

var GENERIC_STREAM_NAMES = {
    "audiostream": true,
    "audio stream": true,
    "playback": true,
    "playback stream": true,
    "alsa playback": true,
    "output": true,
    "stream": true,
    "-": true,
    "/dev/zero": true
};

function cleanText(value, maxLength) {
    if (value === undefined || value === null)
        return "";
    var text = String(value).replace(/[\r\n\t]+/g, " ").trim();
    if (maxLength > 0 && text.length > maxLength)
        return text.slice(0, maxLength);
    return text;
}

function isAudioDevice(node) {
    return !!node && !node.isStream && !!node.audio;
}

function isPlaybackStream(node) {
    return !!node && !!node.isStream && !!node.isSink && !!node.audio;
}

function deviceLabel(node) {
    if (!node)
        return "";
    return cleanText(node.description || node.nickname || node.name, 120);
}

// Keep playback streams in stable creation order so sliders never jump around
// while track titles or stream metadata change.
function sortStreams(streams) {
    return streams.slice().sort(function(first, second) {
        var firstId = first && typeof first.id === "number" ? first.id : 0;
        var secondId = second && typeof second.id === "number" ? second.id : 0;
        return firstId - secondId;
    });
}

function streamTitle(node, tr) {
    var translate = tr || function(text) { return text; };
    if (!node)
        return translate("Unknown application");
    var props = node.properties || {};
    var appName = cleanText(props["application.name"], 80);
    if (appName === "" || appName === "WEBRTC VoiceEngine")
        appName = cleanText(props["application.process.binary"], 80) || appName;
    if (appName !== "")
        return appName;
    var fallback = cleanText(node.nickname || node.description || node.name, 80);
    return fallback !== "" ? fallback : translate("Unknown application");
}

// Meaningful secondary label (such as a track or tab title), skipping generic
// stream placeholders or duplicates of the application title.
function streamSubtitle(node, title) {
    if (!node)
        return "";
    var props = node.properties || {};
    var mediaName = cleanText(props["media.name"], 80);
    if (mediaName === "")
        return "";
    var lower = mediaName.toLowerCase();
    if (GENERIC_STREAM_NAMES[lower])
        return "";
    if (title && lower === cleanText(title, 80).toLowerCase())
        return "";
    return mediaName;
}

function iconCandidates(node) {
    if (!node)
        return [];
    var props = node.properties || {};
    var raw = [
        props["application.icon-name"],
        props["application.id"],
        props["application.process.binary"],
        props["application.name"]
    ];
    var candidates = [];
    for (var i = 0; i < raw.length; i++) {
        var value = cleanText(raw[i], 120);
        if (value !== "" && value !== "WEBRTC VoiceEngine" && candidates.indexOf(value) === -1)
            candidates.push(value);
    }
    return candidates;
}

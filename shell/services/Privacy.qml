pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import qs

// Observe graph metadata only. A muted input can still have an open capture
// link, and a connected but idle camera should not light up the bar.
Singleton {
    id: root

    // Direct screencopy clients may never create a PipeWire stream. Count only
    // the original event, not the paired v2 event containing a window title.
    property int directCasts: 0
    readonly property var castsByOwner: Object.create(null)

    function screencastEvent(data) {
        var [state, owner] = data.split(",");
        if (!owner) return;
        var count = castsByOwner[owner] || 0;
        if (state === "1") {
            castsByOwner[owner] = count + 1;
            directCasts++;
        } else if (state === "0" && count > 0) {
            castsByOwner[owner] = count - 1;
            directCasts--;
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "screencast")
                root.screencastEvent(event.data);
        }
    }

    PwObjectTracker {
        objects: [...Pipewire.nodes.values, ...Pipewire.links.values]
    }

    readonly property var apps: {
        var result = { mic: [], audio: [], camera: [], screen: [] };
        for (var link of Pipewire.links.values) {
            if (link.state !== PwLinkState.Active || !link.source?.ready || !link.target?.ready)
                continue;
            var kind = captureKind(link.source, link.target);
            if (!kind)
                continue;
            var app = appName(link.target);
            // A stereo stream has two links; several apps can share one device.
            if (!result[kind].includes(app))
                result[kind].push(app);
        }
        return result;
    }

    function captureKind(source, target) {
        var props = source.properties;
        var from = props["media.class"];
        if (from === "Video/Source") {
            // The Hyprland and wlroots portals set a stream name, not always a role.
            var portal = /^(xdph-streaming-|xdpw-stream-|xdg-desktop-portal|gnome-shell-screencast|kwin_screencast)/i;
            if (props["media.role"] === "Screen" || target.properties["media.role"] === "Screen"
                || portal.test(source.name) || portal.test(props["media.name"]))
                return "screen";
            return "camera";
        }
        if (target.properties["media.class"] !== "Stream/Input/Audio")
            return "";
        if (from === "Audio/Source" || from === "Audio/Duplex")
            return "mic";
        if (from === "Audio/Sink" || from === "Stream/Output/Audio")
            return "audio";
        return "";
    }

    function appName(node) {
        var props = node.properties;
        var name = props["application.name"];
        if (!name || name === "WEBRTC VoiceEngine")
            name = props["application.process.binary"] || name;
        return String(name || node.name || qsTr("Unknown application")).replace(/[\r\n\t]/g, " ").slice(0, 80);
    }
}

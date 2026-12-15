import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

ShellRoot {
    Bar { id: bar }
    Process { id: mic; command: ["pw-record", "--target", "mic", "-P", "{ application.name=Call }", "-"] }
    Process { id: monitor; command: ["pw-record", "--target", "speaker", "-P", "{ stream.capture.sink=true application.name=Recorder }", "-"] }
    Process { id: playback; command: ["pw-play", "--raw", "--target", "speaker", "/dev/zero"] }
    Process { id: camera }
    Process { id: screen }

    function video(id, app) {
        return ["gst-launch-1.0", "-q", "pipewiresrc", "path=" + id,
                "stream-properties=props,media.class=Stream/Input/Video,application.name=" + app,
                "!", "video/x-raw", "!", "fakesink"];
    }

    function find(item, name) {
        if (item.objectName === name) return item;
        for (var child of item.children) {
            var result = find(child, name);
            if (result) return result;
        }
        return null;
    }

    Timer {
        interval: 80
        running: true
        repeat: true
        property int phase: 0
        property int attempts: 0
        onTriggered: {
            try {
                if (!Quickshell.env("ZS_PRIVACY_TEST") || Quickshell.env("ZS_PRIVACY_TEST") !== Quickshell.env("PIPEWIRE_RUNTIME_DIR"))
                    throw Error("Use run-privacy.sh with a private PipeWire graph");
                if (++attempts > 120) throw Error("Privacy phase " + phase + " timed out");
                if (!bar.windows[0]) return;
                var panel = bar.windows[0].contentItem;
                var group = find(panel, "privacyIndicators");
                if (!find(panel, "speakerStatus")) throw Error("Missing real bar");
                if (!group) throw Error("No privacy indicators on the bar");
                function shown(name, app) {
                    var badge = find(group, name);
                    return badge && badge.visible && badge.width > 0 && badge.Accessible.name.includes(app);
                }
                if (phase === 0) {
                    var cam = Pipewire.nodes.values.find(n => n.name === "cam");
                    var portal = Pipewire.nodes.values.find(n => n.name === "portal");
                    if (!cam || !portal || !Pipewire.defaultAudioSink) return;
                    camera.command = video(cam.id, "Chat");
                    screen.command = video(portal.id, "Share");
                    playback.running = true;
                } else if (phase === 1) {
                    if (!Pipewire.links.values.some(l => l.state === PwLinkState.Active)) return;
                    if (group.visible) throw Error("Playback and idle devices are not capture");
                    mic.running = monitor.running = camera.running = screen.running = true;
                } else if (phase === 2) {
                    if (!shown("micCapture", "Call") || !shown("audioCapture", "Recorder")
                        || !shown("cameraCapture", "Chat") || !shown("screenCapture", "Share")) return;
                    var speaker = find(panel, "speakerStatus");
                    var micIcon = find(group, "micCapture");
                    if (micIcon.width > speaker.width || micIcon.height < Theme.px(24))
                        throw Error("Capture indicators should fit a status slot and retain a full hover target");
                    mic.running = camera.running = false;
                } else if (phase === 3) {
                    if (find(group, "micCapture").visible || find(group, "cameraCapture").visible) return;
                    if (!shown("audioCapture", "Recorder") || !shown("screenCapture", "Share"))
                        throw Error("Stopping one app hid another");
                    Privacy.screencastEvent("1,1");
                    monitor.running = screen.running = false;
                } else if (phase === 4) {
                    if (Privacy.apps.screen.length || Privacy.apps.audio.length) return;
                    // The monitor capture started before the shell saw any events.
                    Privacy.screencastEvent("0,0");
                    if (Privacy.directCasts !== 1 || !shown("screenCapture", "Screen capture active"))
                        throw Error("Unmatched monitor stop hid an active window capture");
                    Privacy.screencastEvent("1,0");
                    Privacy.screencastEvent("0,1");
                    if (!shown("screenCapture", "Screen capture active"))
                        throw Error("Hyprland capture disappeared while one client was still active");
                    Privacy.screencastEvent("0,0");
                } else {
                    if (group.visible) return;
                    console.log("PASS QML regression tests: idle, playback, mic, speaker monitor, camera, screencast and teardown");
                    Qt.quit();
                }
                phase++;
            } catch (error) {
                console.error("FAIL: " + error);
                Qt.exit(1);
            }
        }
    }
}

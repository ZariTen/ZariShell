import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "TestHelpers.js" as T

ShellRoot {
    Bar { id: bar }
    QuickSettings { id: quickSettings }

    Process {
        id: appPlayback
        command: [
            "pw-play", "--raw", "--target", "speaker-a",
            "-P", "{ application.name=\"Music Player\" media.name=\"Cool Song\" }",
            "/dev/zero"
        ]
    }
    Process {
        id: monitorCapture
        command: [
            "pw-record", "--target", "speaker-a",
            "-P", "{ stream.capture.sink=true application.name=\"MonitorApp\" }",
            "-"
        ]
    }

    property var page: quickSettings.window.contentItem
    property int quickPhase: 0
    property var speaker
    property var microphone
    property var playbackNode
    property int attempts: 0
    property int phase: 0

    function finish(ok, message) {
        appPlayback.running = false;
        monitorCapture.running = false;
        if (ok) {
            console.log(message);
            Qt.quit();
        } else {
            console.error(message);
            Qt.exit(1);
        }
    }

    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: {
            try {
                T.check(++attempts < 120, "Timed out in audio test phase " + phase + " (quickPhase " + quickPhase + ")");
                if (!Pipewire.ready || !Pipewire.defaultAudioSink || !Pipewire.defaultAudioSource)
                    return;
                if (!speaker) {
                    var barWindow = bar.windows[0];
                    if (!barWindow) return;
                    var quickButton = T.find(barWindow.contentItem, item => item.Accessible.name === "Quick settings");
                    quickButton.Accessible.pressAction();
                    speaker = Pipewire.nodes.values.find(node => node.name.startsWith("speaker-") && node !== Pipewire.defaultAudioSink);
                    microphone = Pipewire.nodes.values.find(node => node.name.startsWith("mic-") && node !== Pipewire.defaultAudioSource);
                    T.check(speaker && microphone, "Expected an alternate test sink and source");
                    return;
                }
                if (quickPhase < 6) {
                    var quickSlider = T.find(page, item => item.visible && item.Accessible.name === "Output volume");
                    var initialSink = Pipewire.defaultAudioSink;
                    if (!T.find(page, item => item.visible && item.text === "Quick settings") || !initialSink.ready)
                        return;
                    T.check(quickSlider, "Quick Settings must expose an output volume slider");
                    var audio = initialSink.audio;
                    if (!audio.volumes.length) return;
                    if (quickPhase === 0) {
                        quickSlider.moved(0.37);
                    } else if (quickPhase === 1) {
                        if (Math.abs(audio.volume - 0.37) > 0.005 || audio.muted) return;
                        var mute = T.find(page, item => item.visible && item.Accessible.name === "Mute output");
                        T.check(mute, "Quick Settings must provide a mute button");
                        mute.Accessible.pressAction();
                    } else if (quickPhase === 2) {
                        if (!audio.muted) return;
                        var unmute = T.find(page, item => item.visible && item.Accessible.name === "Unmute output");
                        T.check(unmute && quickSlider.value === 0, "Quick Settings must reflect the muted state");
                        unmute.Accessible.pressAction();
                    } else if (quickPhase === 3) {
                        if (audio.muted) return;
                        barWheel("networkStatus");
                    } else if (quickPhase === 4) {
                        T.check(Math.abs(audio.volume - 0.37) < 0.005, "Scrolling over the network icon must not adjust sound");
                        barWheel("speakerStatus");
                    } else {
                        if (Math.abs(audio.volume - 0.42) > 0.005) return;
                        T.check(quickSettings.open, "Speaker scrolling must not close Quick Settings");
                        var details = T.find(page, item => item.visible && item.Accessible.name === "Sound details");
                        T.check(details, "Quick Settings must expose Sound details");
                        details.Accessible.pressAction();
                    }
                    quickPhase++;
                    return;
                }

                var outputPicker = T.findByName(page, "outputDevicePicker");
                if (!outputPicker || !outputPicker.visible)
                    return;

                if (phase === 0) {
                    T.check(T.find(page, item => item.visible && item.Accessible.name === "Output volume"),
                          "The Sound panel must contain the output volume slider");
                    T.check(!T.find(page, item => item.visible && item.title === speaker.name),
                          "Output device list must be collapsed by default");
                    outputPicker.Accessible.pressAction();
                    phase = 1;
                    return;
                }
                if (phase === 1) {
                    var output = T.find(page, item => item.visible && item.title === speaker.name);
                    if (!output)
                        return;
                    T.check(!output.highlighted, "Inactive speaker must not be highlighted");
                    output.clicked();
                    phase = 2;
                    return;
                }
                if (phase === 2) {
                    if (Pipewire.defaultAudioSink !== speaker)
                        return;
                    T.check(!T.find(page, item => item.visible && item.title === speaker.name),
                          "Selecting an output device must collapse the picker");
                    var inputPicker = T.findByName(page, "inputDevicePicker");
                    T.check(inputPicker && inputPicker.visible, "Input device picker must be visible with multiple microphones");
                    inputPicker.Accessible.pressAction();
                    phase = 3;
                    return;
                }
                if (phase === 3) {
                    var input = T.find(page, item => item.visible && item.title === microphone.name);
                    if (!input)
                        return;
                    T.check(!input.highlighted, "Inactive microphone must not be highlighted");
                    input.clicked();
                    phase = 4;
                    return;
                }
                if (phase === 4) {
                    if (Pipewire.defaultAudioSource !== microphone)
                        return;
                    T.check(Pipewire.defaultAudioSink === speaker, "Switching inputs must not change the output");
                    var micMute = T.findByName(page, "microphoneMute");
                    T.check(micMute && micMute.visible, "Microphone must expose a mute button");
                    var slider = T.findByName(page, "microphoneVolume");
                    T.check(slider && slider.visible, "The selected microphone must have a volume control");
                    if (!microphone.ready || !microphone.audio.volumes.length)
                        return;
                    micMute.Accessible.pressAction();
                    phase = 5;
                    return;
                }
                var micSlider = T.findByName(page, "microphoneVolume");
                if (phase === 5) {
                    if (!microphone.audio.muted)
                        return;
                    microphone.audio.volume = 1.20;
                    phase = 6;
                    return;
                }
                if (phase === 6) {
                    if (Math.abs(micSlider.value - 1.20) > 0.005)
                        return;
                    micSlider.Keys.rightPressed(null);
                    phase = 7;
                    return;
                }
                if (phase === 7) {
                    T.check(Math.abs(micSlider.value - 1.20) < 0.005, "Right must not lower an externally boosted microphone");
                    micSlider.Keys.leftPressed(null);
                    phase = 8;
                    return;
                }
                if (phase === 8) {
                    T.check(Math.abs(micSlider.value - 1.15) < 0.005, "Left must lower an externally boosted microphone one step");
                    T.check(microphone.audio.muted, "Keyboard volume controls must preserve microphone mute");
                    micSlider.moved(0.42);
                    phase = 9;
                    return;
                }
                if (phase === 9) {
                    if (Math.abs(microphone.audio.volume - 0.42) > 0.005 || Math.abs(micSlider.value - 0.42) > 0.005)
                        return;
                    T.check(microphone.audio.muted, "Changing microphone volume must not unmute it");
                    if (!speaker.ready || !speaker.audio.volumes.length) return;
                    var outputSlider = T.find(page, item => item.visible && item.Accessible.name === "Output volume");
                    T.check(outputSlider, "Output volume must follow the selected speaker");
                    outputSlider.moved(0.58);
                    phase = 10;
                    return;
                }
                if (phase === 10) {
                    if (Math.abs(speaker.audio.volume - 0.58) > 0.005 || speaker.audio.muted)
                        return;
                    T.check(T.find(page, item => item.visible && item.text === "No apps playing"),
                          "Apps section must show empty state before playback starts");
                    appPlayback.running = true;
                    monitorCapture.running = true;
                    phase = 11;
                    return;
                }
                if (phase === 11) {
                    var appSlider = T.find(page, item => item.visible && item.Accessible.name === "Music Player volume");
                    playbackNode = Pipewire.nodes.values.find(node => node.isStream && node.isSink && node.ready
                        && node.properties && node.properties["application.name"] === "Music Player");
                    if (!appSlider || !playbackNode || !playbackNode.audio || !playbackNode.audio.volumes.length)
                        return;
                    T.check(!T.find(page, item => item.visible && item.Accessible.name === "MonitorApp volume"),
                          "Capture streams must not appear as playback app sliders");
                    T.check(T.find(page, item => item.visible && item.text === "\u00b7 Cool Song"),
                          "Meaningful stream subtitle must appear next to the app name");
                    appSlider.moved(0.45);
                    phase = 12;
                    return;
                }
                if (phase === 12) {
                    if (Math.abs(playbackNode.audio.volume - 0.45) > 0.005 || playbackNode.audio.muted)
                        return;
                    var muteApp = T.find(page, item => item.visible && item.Accessible.name === "Mute Music Player");
                    T.check(muteApp, "App volume row must expose a mute button");
                    muteApp.Accessible.pressAction();
                    phase = 13;
                    return;
                }
                if (phase === 13) {
                    if (!playbackNode.audio.muted)
                        return;
                    var unmuteApp = T.find(page, item => item.visible && item.Accessible.name === "Unmute Music Player");
                    var appSliderMuted = T.find(page, item => item.visible && item.Accessible.name === "Music Player volume");
                    T.check(unmuteApp && appSliderMuted && appSliderMuted.value === 0,
                          "App volume row must reflect the muted state");
                    appSliderMuted.moved(0.62);
                    phase = 14;
                    return;
                }
                if (phase === 14) {
                    if (playbackNode.audio.muted || Math.abs(playbackNode.audio.volume - 0.62) > 0.005)
                        return;
                    appPlayback.running = false;
                    monitorCapture.running = false;
                    phase = 15;
                    return;
                }
                if (!T.find(page, item => item.visible && item.text === "No apps playing"))
                    return;
                finish(true, "PASS QML regression tests: quick volume, collapsible pickers, mic mute/volume, and per-app sliders");
            } catch (error) {
                finish(false, "FAIL QML regression tests: " + error.message);
            }
        }
    }

    function barWheel(statusName) {
        var button = T.find(bar.windows[0].contentItem, item => item.Accessible.name === "Quick settings");
        var status = T.findByName(button, statusName);
        T.check(status, "Missing bar status: " + statusName);
        var center = status.mapToItem(button, status.width / 2, status.height / 2);
        button.wheel({ x: center.x, y: center.y, angleDelta: Qt.point(0, 120) });
    }
}

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

ShellRoot {
    Bar { id: bar }
    QuickSettings { id: quickSettings }
    property var page: quickSettings.window.contentItem
    property int quickPhase: 0
    property var speaker
    property var microphone
    property int attempts: 0
    property int phase: 0

    function check(value, message) {
        if (!value) throw new Error(message);
    }

    function find(item, predicate) {
        if (predicate(item)) return item;
        for (var child of item.children || []) {
            var found = find(child, predicate);
            if (found) return found;
        }
        return null;
    }

    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: {
            try {
                check(++attempts < 80, "Timed out in audio test phase " + phase);
                if (!Pipewire.ready || !Pipewire.defaultAudioSink || !Pipewire.defaultAudioSource)
                    return;
                if (!speaker) {
                    var barWindow = bar.windows[0];
                    if (!barWindow) return;
                    var quickButton = find(barWindow.contentItem, item => item.Accessible.name === "Quick settings");
                    quickButton.Accessible.pressAction();
                    speaker = Pipewire.nodes.values.find(node => node.name.startsWith("speaker-") && node !== Pipewire.defaultAudioSink);
                    microphone = Pipewire.nodes.values.find(node => node.name.startsWith("mic-") && node !== Pipewire.defaultAudioSource);
                    check(speaker && microphone, "Expected an alternate test sink and source");
                    return;
                }
                if (quickPhase < 6) {
                    var quickSlider = find(page, item => item.visible && item.Accessible.name === "Output volume");
                    var initialSink = Pipewire.defaultAudioSink;
                    if (!find(page, item => item.visible && item.text === "Quick settings") || !initialSink.ready)
                        return;
                    check(quickSlider, "Quick Settings must expose an output volume slider");
                    var audio = initialSink.audio;
                    if (!audio.volumes.length) return;
                    if (quickPhase === 0) {
                        quickSlider.moved(0.37);
                    } else if (quickPhase === 1) {
                        if (Math.abs(audio.volume - 0.37) > 0.005 || audio.muted) return;
                        var mute = find(page, item => item.visible && item.Accessible.name === "Mute output");
                        check(mute, "Quick Settings must provide a mute button");
                        mute.Accessible.pressAction();
                    } else if (quickPhase === 2) {
                        if (!audio.muted) return;
                        var unmute = find(page, item => item.visible && item.Accessible.name === "Unmute output");
                        check(unmute && quickSlider.value === 0, "Quick Settings must reflect the muted state");
                        unmute.Accessible.pressAction();
                    } else if (quickPhase === 3) {
                        if (audio.muted) return;
                        barWheel("networkStatus");
                    } else if (quickPhase === 4) {
                        check(Math.abs(audio.volume - 0.37) < 0.005, "Scrolling over the network icon must not adjust sound");
                        barWheel("speakerStatus");
                    } else {
                        if (Math.abs(audio.volume - 0.42) > 0.005) return;
                        check(quickSettings.open, "Speaker scrolling must not close Quick Settings");
                        var details = find(page, item => item.visible && item.Accessible.name === "Sound details");
                        check(details, "Quick Settings must expose Sound details");
                        details.Accessible.pressAction();
                    }
                    quickPhase++;
                    return;
                }
                var output = find(page, item => item.title === speaker.name);
                if (!output)
                    return;
                if (phase === 0) {
                    check(find(page, item => item.Accessible.name === "Output volume"),
                          "The Sound panel must contain the output volume slider");
                    check(!output.highlighted, "Inactive speaker must not be highlighted");
                    output.clicked();
                    phase = 1;
                    return;
                }
                if (phase === 1) {
                    if (Pipewire.defaultAudioSink !== speaker || !output.highlighted)
                        return;
                    var input = find(page, item => item.title === microphone.name);
                    check(input, "An alternate microphone must be selectable");
                    check(!input.highlighted, "Inactive microphone must not be highlighted");
                    input.clicked();
                    phase = 2;
                    return;
                }
                if (Pipewire.defaultAudioSource !== microphone || !find(page, item => item.title === microphone.name && item.highlighted))
                    return;
                check(Pipewire.defaultAudioSink === speaker, "Switching inputs must not change the output");
                var slider = find(page, item => item.objectName === "microphoneVolume");
                check(slider, "The selected microphone must have a volume control");
                if (!microphone.ready || !microphone.audio.volumes.length)
                    return;
                if (phase === 2) {
                    microphone.audio.muted = true;
                    microphone.audio.volume = 1.20;
                    phase = 3;
                    return;
                }
                if (phase === 3) {
                    if (!microphone.audio.muted || Math.abs(slider.value - 1.20) > 0.005)
                        return;
                    slider.Keys.rightPressed(null);
                    phase = 4;
                    return;
                }
                if (phase === 4) {
                    check(Math.abs(slider.value - 1.20) < 0.005, "Right must not lower an externally boosted microphone");
                    slider.Keys.leftPressed(null);
                    phase = 5;
                    return;
                }
                if (phase === 5) {
                    check(Math.abs(slider.value - 1.15) < 0.005, "Left must lower an externally boosted microphone one step");
                    check(microphone.audio.muted, "Keyboard volume controls must preserve microphone mute");
                    slider.moved(0.42);
                    phase = 6;
                    return;
                }
                if (phase === 6) {
                    if (Math.abs(microphone.audio.volume - 0.42) > 0.005 || Math.abs(slider.value - 0.42) > 0.005)
                        return;
                    check(microphone.audio.muted, "Changing microphone volume must not unmute it");
                    if (!speaker.ready || !speaker.audio.volumes.length) return;
                    var outputSlider = find(page, item => item.visible && item.Accessible.name === "Output volume");
                    check(outputSlider, "Output volume must follow the selected speaker");
                    outputSlider.moved(0.58);
                    phase = 7;
                    return;
                }
                if (Math.abs(speaker.audio.volume - 0.58) > 0.005 || speaker.audio.muted) return;
                console.log("PASS QML regression tests: quick volume, mute, speaker scroll, default devices and microphone volume");
            } catch(error) {
                console.error("FAIL QML regression tests: " + error.message);
                Qt.exit(1);
                return;
            }
            Qt.quit();
        }
    }

    function barWheel(statusName) {
        var button = find(bar.windows[0].contentItem, item => item.Accessible.name === "Quick settings");
        var status = find(button, item => item.objectName === statusName);
        check(status, "Missing bar status: " + statusName);
        var center = status.mapToItem(button, status.width / 2, status.height / 2);
        button.wheel({ x: center.x, y: center.y, angleDelta: Qt.point(0, 120) });
    }
}

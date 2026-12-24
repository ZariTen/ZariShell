import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "TestHelpers.js" as T

ShellRoot {
    Bar { id: bar }
    QuickSettings { id: quickSettings }
    property var page: quickSettings.window.contentItem
    property int quickPhase: 0
    property var speaker
    property var microphone
    property int attempts: 0
    property int phase: 0

    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: {
            try {
                T.check(++attempts < 80, "Timed out in audio test phase " + phase);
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
                var output = T.find(page, item => item.title === speaker.name);
                if (!output)
                    return;
                if (phase === 0) {
                    T.check(T.find(page, item => item.Accessible.name === "Output volume"),
                          "The Sound panel must contain the output volume slider");
                    T.check(!output.highlighted, "Inactive speaker must not be highlighted");
                    output.clicked();
                    phase = 1;
                    return;
                }
                if (phase === 1) {
                    if (Pipewire.defaultAudioSink !== speaker || !output.highlighted)
                        return;
                    var input = T.find(page, item => item.title === microphone.name);
                    T.check(input, "An alternate microphone must be selectable");
                    T.check(!input.highlighted, "Inactive microphone must not be highlighted");
                    input.clicked();
                    phase = 2;
                    return;
                }
                if (Pipewire.defaultAudioSource !== microphone || !T.find(page, item => item.title === microphone.name && item.highlighted))
                    return;
                T.check(Pipewire.defaultAudioSink === speaker, "Switching inputs must not change the output");
                var slider = T.findByName(page, "microphoneVolume");
                T.check(slider, "The selected microphone must have a volume control");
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
                    T.check(Math.abs(slider.value - 1.20) < 0.005, "Right must not lower an externally boosted microphone");
                    slider.Keys.leftPressed(null);
                    phase = 5;
                    return;
                }
                if (phase === 5) {
                    T.check(Math.abs(slider.value - 1.15) < 0.005, "Left must lower an externally boosted microphone one step");
                    T.check(microphone.audio.muted, "Keyboard volume controls must preserve microphone mute");
                    slider.moved(0.42);
                    phase = 6;
                    return;
                }
                if (phase === 6) {
                    if (Math.abs(microphone.audio.volume - 0.42) > 0.005 || Math.abs(slider.value - 0.42) > 0.005)
                        return;
                    T.check(microphone.audio.muted, "Changing microphone volume must not unmute it");
                    if (!speaker.ready || !speaker.audio.volumes.length) return;
                    var outputSlider = T.find(page, item => item.visible && item.Accessible.name === "Output volume");
                    T.check(outputSlider, "Output volume must follow the selected speaker");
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
        var button = T.find(bar.windows[0].contentItem, item => item.Accessible.name === "Quick settings");
        var status = T.findByName(button, statusName);
        T.check(status, "Missing bar status: " + statusName);
        var center = status.mapToItem(button, status.width / 2, status.height / 2);
        button.wheel({ x: center.x, y: center.y, angleDelta: Qt.point(0, 120) });
    }
}

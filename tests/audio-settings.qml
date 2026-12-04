import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

ShellRoot {
    SoundPanel { id: sound }
    QuickSettings { id: quickSettings }
    property var page: sound.window.contentItem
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

    function countVisibleSliders(item) {
        if (!item.visible) return 0;
        var count = typeof item.moved === "function" && item.interactive === true ? 1 : 0;
        for (var child of item.children || []) count += countVisibleSliders(child);
        return count;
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
                    ShellState.toggle("quicksettings");
                    speaker = Pipewire.nodes.values.find(node => node.name.startsWith("speaker-") && node !== Pipewire.defaultAudioSink);
                    microphone = Pipewire.nodes.values.find(node => node.name.startsWith("mic-") && node !== Pipewire.defaultAudioSource);
                    check(speaker && microphone, "Expected an alternate test sink and source");
                    return;
                }
                if (quickSettings.open) {
                    var quickContent = quickSettings.window.contentItem;
                    if (!find(quickContent, item => item.visible && item.text === "Quick settings"))
                        return;
                    check(countVisibleSliders(quickContent) === (quickSettings.hasBacklight ? 1 : 0),
                          "Quick settings may show brightness but must not show output volume");
                    ShellState.toggle("sound");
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
                console.log("PASS QML regression tests: switching defaults and adjusting output and microphone volume");
            } catch(error) {
                console.error("FAIL QML regression tests: " + error.message);
                Qt.exit(1);
                return;
            }
            Qt.quit();
        }
    }
}

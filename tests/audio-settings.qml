import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

ShellRoot {
    Window {
        width: 380
        height: 480
        visible: true
        Item { id: scene; anchors.fill: parent }
    }
    property var page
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
                if (!page) {
                    var quickSettings = Qt.createComponent(Qt.resolvedUrl("QuickSettings.qml"));
                    check(quickSettings.status === Component.Ready, "Quick settings must load: " + quickSettings.errorString());
                    var component = Qt.createComponent(Qt.resolvedUrl("SoundPage.qml"));
                    check(component.status === Component.Ready, "Sound page must load: " + component.errorString());
                    page = component.createObject(scene, { shown: true, width: 380 });
                    check(page, "Sound page must open");
                    page.height = Qt.binding(() => page.implicitHeight);
                    speaker = Pipewire.nodes.values.find(node => node.name.startsWith("speaker-") && node !== Pipewire.defaultAudioSink);
                    microphone = Pipewire.nodes.values.find(node => node.name.startsWith("mic-") && node !== Pipewire.defaultAudioSource);
                    check(speaker && microphone, "Expected an alternate test sink and source");
                }
                var output = find(page, item => item.title === speaker.name);
                if (!output)
                    return;
                if (phase === 0) {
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
                if (Math.abs(microphone.audio.volume - 0.42) > 0.005 || Math.abs(slider.value - 0.42) > 0.005)
                    return;
                check(microphone.audio.muted, "Changing microphone volume must not unmute it");
                console.log("PASS QML regression tests: switching defaults and adjusting microphone gain without unmuting");
            } catch(error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }
}

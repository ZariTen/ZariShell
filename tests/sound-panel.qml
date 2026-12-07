import QtQuick
import Quickshell

ShellRoot {
    Bar { id: bar }
    QuickSettings { id: quickSettings }

    property var quickButton
    property int attempts: 0
    property int phase: 0

    function check(condition, message) {
        if (!condition) throw new Error(message);
    }

    function find(item, predicate) {
        if (predicate(item)) return item;
        for (var child of item.children || []) {
            var found = find(child, predicate);
            if (found) return found;
        }
        return null;
    }

    function visibleLabel(label) {
        return item => item.visible && (item.text === label || item.Accessible.name === label);
    }

    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: {
            try {
                check(++attempts < 60, "Timed out in Quick Settings audio navigation phase " + phase);
                if (phase === 0) {
                    var barWindow = bar.windows[0];
                    if (!barWindow) return;
                    quickButton = find(barWindow.contentItem, visibleLabel("Quick settings"));
                    check(quickButton, "The bar must expose a Quick Settings button");
                    quickButton.Accessible.pressAction();
                    phase = 1;
                    return;
                }
                var content = quickSettings.window.contentItem;
                var home = find(content, visibleLabel("Quick settings"));
                if (phase === 1) {
                    if (!home) return;
                    check(find(quickButton, item => item.objectName === "networkStatus"), "Network must be inside the shared button");
                    check(find(quickButton, item => item.objectName === "speakerStatus"), "Speaker must be inside the shared button");
                    check(!find(bar.windows[0].contentItem, visibleLabel("Sound")), "Sound must not have a separate bar button");
                    var details = find(content, visibleLabel("Sound details"));
                    check(details && details.enabled, "Sound details must be accessible without an audio device");
                    check(!find(content, visibleLabel("Output volume")), "The slider must not be shown without an audio device");
                    details.Accessible.pressAction();
                    phase = 2;
                } else if (phase === 2) {
                    if (!find(content, visibleLabel("Sound output"))) return;
                    check(quickSettings.open && quickButton.active, "Sound must stay in the active Quick Settings panel");
                    check(!home, "The Quick Settings home must be hidden when viewing Sound");
                    check(find(content, visibleLabel("Microphone input")), "Sound must show the microphone picker");
                    check(find(content, visibleLabel("No sound outputs available")), "Sound must show the empty state");
                    var back = find(content, visibleLabel("Back"));
                    check(back, "Sound must have an accessible Back button");
                    back.Accessible.pressAction();
                    phase = 3;
                } else if (phase === 3) {
                    if (!home) return;
                    check(!find(content, visibleLabel("Sound output")), "Back must return to the Quick Settings home");
                    quickButton.Accessible.pressAction();
                    check(!quickSettings.open, "The shared button must toggle Quick Settings closed");
                    // This is the same action used by `ipc call panel toggle sound`.
                    ShellState.toggle("sound");
                    check(quickSettings.open, "The existing Sound shortcut must open Quick Settings");
                    phase = 4;
                } else {
                    if (!find(content, visibleLabel("Sound output"))) return;
                    ShellState.toggle("sound");
                    check(!quickSettings.open, "The Sound shortcut must toggle the panel closed");
                    quickButton.Accessible.pressAction();
                    check(find(content, visibleLabel("Quick settings")), "The bar must reopen on the Quick Settings home");
                    console.log("PASS QML regression tests: shared Quick Settings button and Sound navigation without devices");
                    Qt.quit();
                }
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
                Qt.exit(1);
            }
        }
    }
}

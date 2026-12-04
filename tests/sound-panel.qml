import QtQuick
import Quickshell

ShellRoot {
    Bar { id: bar }
    QuickSettings { id: quickSettings }
    SoundPanel { id: soundPanel }

    property var soundButton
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
                check(++attempts < 60, "Timed out in sound panel test phase " + phase);
                if (phase === 0) {
                    var barWindow = bar.windows[0];
                    if (!barWindow) return;
                    var quickButton = find(barWindow.contentItem, item => item.visible && item.Accessible.name === "Quick settings");
                    check(quickButton, "The bar must still open Quick settings separately");
                    quickButton.clicked({ button: Qt.LeftButton });
                    soundButton = find(barWindow.contentItem, item => item.visible && item.Accessible.name === "Sound");
                    phase = 1;
                } else if (phase === 1) {
                    var quickContent = quickSettings.window.contentItem;
                    if (!find(quickContent, visibleLabel("Quick settings"))) return;
                    check(soundButton, "The bar must expose a separate Sound button");
                    check(!find(quickContent, visibleLabel("Sound")), "Quick settings must not show the Sound button");
                    check(!find(quickContent, visibleLabel("Output volume")), "Quick settings must not show output volume");
                    ShellState.close();
                    soundButton.clicked({ button: Qt.LeftButton });
                    phase = 2;
                } else {
                    check(!quickSettings.open, "Opening Sound must leave Quick settings");
                    var soundContent = soundPanel.window.contentItem;
                    if (!find(soundContent, visibleLabel("Sound output"))) return;
                    check(find(soundContent, visibleLabel("Microphone input")), "Sound must show the microphone picker");
                    check(find(soundContent, visibleLabel("No sound outputs available")), "Sound must be accessible without an audio device");
                    check(!find(soundContent, visibleLabel("Output volume")), "No output volume control should be visible without a device");
                    soundButton.Accessible.pressAction();
                    check(!soundPanel.window.open, "Activating the bar button again must close Sound");
                    console.log("PASS QML regression tests: standalone bar Sound panel");
                    Qt.quit();
                }
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
                Qt.exit(1);
            }
        }
    }
}

import QtQuick
import Quickshell
import "TestHelpers.js" as T

ShellRoot {
    Bar { id: bar }
    QuickSettings { id: quickSettings }

    property var quickButton
    property int attempts: 0
    property int phase: 0

    function visibleLabel(label) {
        return item => item.visible && (item.text === label || item.Accessible.name === label);
    }

    Timer {
        interval: 100
        running: true
        repeat: true
        onTriggered: {
            try {
                T.check(++attempts < 60, "Timed out in Quick Settings audio navigation phase " + phase);
                if (phase === 0) {
                    var barWindow = bar.windows[0];
                    if (!barWindow) return;
                    quickButton = T.find(barWindow.contentItem, visibleLabel("Quick settings"));
                    T.check(quickButton, "The bar must expose a Quick Settings button");
                    quickButton.Accessible.pressAction();
                    phase = 1;
                    return;
                }
                var content = quickSettings.window.contentItem;
                var home = T.find(content, visibleLabel("Quick settings"));
                if (phase === 1) {
                    if (!home) return;
                    T.check(T.findByName(quickButton, "networkStatus"), "Network must be inside the shared button");
                    T.check(T.findByName(quickButton, "speakerStatus"), "Speaker must be inside the shared button");
                    T.check(!T.find(bar.windows[0].contentItem, visibleLabel("Sound")), "Sound must not have a separate bar button");
                    var details = T.find(content, visibleLabel("Sound details"));
                    T.check(details && details.enabled, "Sound details must be accessible without an audio device");
                    T.check(!T.find(content, visibleLabel("Output volume")), "The slider must not be shown without an audio device");
                    details.Accessible.pressAction();
                    phase = 2;
                } else if (phase === 2) {
                    if (!T.find(content, visibleLabel("Output"))) return;
                    T.check(quickSettings.open && quickButton.active, "Sound must stay in the active Quick Settings panel");
                    T.check(!home, "The Quick Settings home must be hidden when viewing Sound");
                    T.check(T.find(content, visibleLabel("Input")), "Sound must show the input section");
                    T.check(T.find(content, visibleLabel("No output devices")), "Sound must show the empty output state");
                    T.check(T.find(content, visibleLabel("No input devices")), "Sound must show the empty input state");
                    T.check(T.find(content, visibleLabel("Apps")), "Sound must show the apps section");
                    T.check(T.find(content, visibleLabel("No apps playing")), "Sound must show the empty apps state");
                    var back = T.find(content, visibleLabel("Back"));
                    T.check(back, "Sound must have an accessible Back button");
                    back.Accessible.pressAction();
                    phase = 3;
                } else if (phase === 3) {
                    if (!home) return;
                    T.check(!T.find(content, visibleLabel("Output")), "Back must return to the Quick Settings home");
                    quickButton.Accessible.pressAction();
                    T.check(!quickSettings.open, "The shared button must toggle Quick Settings closed");
                    // This is the same action used by `ipc call panel toggle sound`.
                    ShellState.toggle("sound");
                    T.check(quickSettings.open, "The existing Sound shortcut must open Quick Settings");
                    phase = 4;
                } else {
                    if (!T.find(content, visibleLabel("Output"))) return;
                    ShellState.toggle("sound");
                    T.check(!quickSettings.open, "The Sound shortcut must toggle the panel closed");
                    quickButton.Accessible.pressAction();
                    T.check(T.find(content, visibleLabel("Quick settings")), "The bar must reopen on the Quick Settings home");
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

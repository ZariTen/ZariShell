import QtQuick
import Quickshell
import "TestHelpers.js" as T

ShellRoot {
    QuickSettings { id: quickSettings }
    SettingsPanel { id: settings }
    property var about
    property int attempts: 0

    Timer {
        id: verifyCommit
        interval: 50
        repeat: true
        onTriggered: {
            var commit = Quickshell.env("ZARISHELL_TEST_COMMIT");
            if (!commit && !about.resolvingCommit) {
                if (T.find(about, item => item.visible && item.text === "Commit"))
                    fail("Do not show a commit for an unrelated checkout");
                else
                    finish();
            } else if (commit && T.find(about, item => item.visible && item.text === commit))
                finish();
            else if (++attempts >= 40)
                fail("About must show commit " + commit);
        }
    }

    Timer {
        interval: 100
        running: true
        onTriggered: checkNavigation()
    }

    function checkNavigation() {
        try {
            ShellState.toggle("quicksettings");
            var cog = T.find(quickSettings.window, item => item.visible && item.codepoint === 0xF062E && item.clicked);
            T.check(cog, "Quick Settings must still offer a shortcut to Settings");
            cog.clicked(null);
            T.check(settings.open && !quickSettings.open, "The shortcut must open Settings");
            var button = sectionButton("About");
            T.check(button, "Settings must offer a dedicated About section");
            button.Accessible.pressAction();
            T.check(button.active, "Selecting About must highlight its navigation entry");
            about = T.find(settings.window, item => item.visible && typeof item.resolvingCommit === "boolean");
            T.check(about, "Selecting About must show its content");
            T.check(T.find(about, item => item.visible && item.text === "ZariShell"), "About must identify the shell");
            T.check(T.find(about, item => item.visible && item.text === "MIT"), "About must show the project license");
            T.check(T.find(about, item => item.visible && item.text === Theme.name), "About must show the active theme");
            T.check(!T.find(settings.window, item => item.visible && item.text === "Restore defaults"), "About must not offer to reset settings");
            var version = Quickshell.env("ZARISHELL_TEST_VERSION");
            T.check(Boolean(T.find(about, item => item.visible && item.text === "Version")) === Boolean(version),
                  "Only show a version when one is supplied");
            if (version)
                T.check(T.find(about, item => item.visible && item.text === version), "About must show the supplied version");
            verifyCommit.start();
        } catch (error) {
            fail(error.message);
        }
    }

    function sectionButton(title) {
        return T.find(settings.window, item => item.visible && item.clicked && item.modelData?.title === title);
    }

    function finish() {
        verifyCommit.stop();
        try {
            var appearance = sectionButton("Appearance");
            T.check(appearance, "Other Settings sections must remain available");
            appearance.clicked(null);
            T.check(appearance.active && !about.visible, "Switching sections must hide the About content");
            ShellState.toggle("quicksettings");
            T.check(!T.find(quickSettings.window, item => item.visible && item.text === "About"), "Quick Settings must not contain an About shortcut");
            console.log("PASS QML regression tests: About navigation and shell metadata");
        } catch (error) {
            fail(error.message);
            return;
        }
        Qt.callLater(Qt.quit);
    }

    function fail(message) {
        verifyCommit.stop();
        console.error("FAIL QML regression tests: " + message);
        Qt.callLater(() => Qt.exit(1));
    }
}

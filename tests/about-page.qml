import QtQuick
import Quickshell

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
                if (find(about, item => item.visible && item.text === "Commit"))
                    fail("Do not show a commit for an unrelated checkout");
                else
                    finish();
            } else if (commit && find(about, item => item.visible && item.text === commit))
                finish();
            else if (++attempts >= 40)
                fail("About must show commit " + commit);
        }
    }

    function check(value, message) {
        if (!value) throw new Error(message);
    }

    function find(item, predicate) {
        if (predicate(item)) return item;
        if (item.contentItem) {
            var inWindow = find(item.contentItem, predicate);
            if (inWindow) return inWindow;
        }
        for (var child of item.children || item.data || []) {
            var found = find(child, predicate);
            if (found) return found;
        }
        return null;
    }

    Timer {
        interval: 100
        running: true
        onTriggered: checkNavigation()
    }

    function checkNavigation() {
        try {
            ShellState.toggle("quicksettings");
            var cog = find(quickSettings.window, item => item.visible && item.codepoint === 0xF062E && item.clicked);
            check(cog, "Quick Settings must still offer a shortcut to Settings");
            cog.clicked(null);
            check(settings.open && !quickSettings.open, "The shortcut must open Settings");
            var button = sectionButton("About");
            check(button, "Settings must offer a dedicated About section");
            button.Accessible.pressAction();
            check(button.active, "Selecting About must highlight its navigation entry");
            about = find(settings.window, item => item.visible && typeof item.resolvingCommit === "boolean");
            check(about, "Selecting About must show its content");
            check(find(about, item => item.visible && item.text === "ZariShell"), "About must identify the shell");
            check(find(about, item => item.visible && item.text === "MIT"), "About must show the project license");
            check(find(about, item => item.visible && item.text === Theme.name), "About must show the active theme");
            check(!find(settings.window, item => item.visible && item.text === "Restore defaults"), "About must not offer to reset settings");
            var version = Quickshell.env("ZARISHELL_TEST_VERSION");
            check(Boolean(find(about, item => item.visible && item.text === "Version")) === Boolean(version),
                  "Only show a version when one is supplied");
            if (version)
                check(find(about, item => item.visible && item.text === version), "About must show the supplied version");
            verifyCommit.start();
        } catch (error) {
            fail(error.message);
        }
    }

    function sectionButton(title) {
        return find(settings.window, item => item.visible && item.clicked && item.modelData?.title === title);
    }

    function finish() {
        verifyCommit.stop();
        try {
            var appearance = sectionButton("Appearance");
            check(appearance, "Other Settings sections must remain available");
            appearance.clicked(null);
            check(appearance.active && !about.visible, "Switching sections must hide the About content");
            ShellState.toggle("quicksettings");
            check(!find(quickSettings.window, item => item.visible && item.text === "About"), "Quick Settings must not contain an About shortcut");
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

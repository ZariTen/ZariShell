import QtQuick
import Quickshell

ShellRoot {
    QuickSettings { id: settings }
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

    Component.onCompleted: {
        try {
            var panel = settings.window;
            var button = find(panel, item => item.text === "About" && item.clicked);
            check(button, "Quick settings must offer an About button");
            ShellState.toggle("quicksettings");
            check(button.visible, "About must be visible on the main page");
            button.Accessible.pressAction();
            about = find(panel, item => item.title === "About" && item.shown);
            check(about, "Activating About must show its page");
            check(find(about, item => item.visible && item.text === "ZariShell"), "About must identify the shell");
            check(find(about, item => item.visible && item.text === "MIT"), "About must show the project license");
            check(find(about, item => item.visible && item.text === Theme.name), "About must show the active theme");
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

    function finish() {
        verifyCommit.stop();
        try {
            var panel = settings.window;
            var button = find(panel, item => item.text === "About" && item.clicked);
            about.back();
            check(!about.shown && button.visible, "Back must return to the controls");
            button.clicked(null);
            check(panel.canGoBack, "Escape must go back instead of closing the panel");
            panel.back();
            check(!about.shown && button.visible, "Escape must return to the controls");
            button.clicked(null);
            ShellState.close();
            ShellState.toggle("quicksettings");
            check(!about.shown && button.visible, "Reopening must start at the main page");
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

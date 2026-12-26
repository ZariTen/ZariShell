import QtQuick
import Quickshell

ShellRoot {
    id: root
    property string livePanel: ""
    property var trayModel: [app]

    Item { id: hostContent; width: 400; height: 300 }
    QtObject { id: host; property var contentItem: hostContent }
    QtObject {
        id: app
        property string icon: ""
        property string title: "Test app"
        property bool hasMenu: true
        property bool onlyMenu: false
        property var calls: []
        function activate() { calls.push("activate"); }
        function secondaryActivate() { calls.push("secondary"); }
        function display(window, x, y) {
            if (window !== host || !isFinite(x) || !isFinite(y))
                throw new Error("Invalid tray menu anchor");
            calls.push("menu");
        }
        function scroll(delta, horizontal) { calls.push("scroll:" + delta + ":" + horizontal); }
    }

    LazyLoader {
        id: trayLoader
        active: root.livePanel === "tray"
        TrayPanel {
            model: root.trayModel
        }
    }

    Timer {
        interval: 150; running: true
        onTriggered: {
            try {
                var component = Qt.createComponent("bar/TrayItems.qml");
                if (component.status !== Component.Ready)
                    throw new Error("Tray popup items unavailable: " + component.errorString());
                var grid = component.createObject(hostContent, { model: [app], menuWindow: host });
                if (!grid)
                    throw new Error("Cannot create tray popup items");
                grid.forceLayout();
                var button = grid.itemAtIndex(0);
                if (!button)
                    throw new Error("Tray app is inaccessible");
                ShellState.panel = "tray";
                button.clicked({ button: Qt.LeftButton, x: 8, y: 8 });
                if (ShellState.panel !== "")
                    throw new Error("App activation leaves the tray overlay open");
                ShellState.panel = "tray";
                button.clicked({ button: Qt.RightButton, x: 8, y: 8 });
                if (ShellState.panel !== "tray")
                    throw new Error("Tray closed while its native menu needs its parent window");
                button.clicked({ button: Qt.MiddleButton, x: 8, y: 8 });
                if (ShellState.panel !== "")
                    throw new Error("Secondary activation leaves the tray overlay open");
                button.wheel({ angleDelta: Qt.point(0, -120) });
                app.onlyMenu = true;
                button.clicked({ button: Qt.LeftButton, x: 8, y: 8 });
                app.onlyMenu = false;
                app.hasMenu = false;
                button.clicked({ button: Qt.RightButton, x: 8, y: 8 });
                button.Accessible.pressAction();
                var expected = ["activate", "menu", "secondary", "scroll:-120:false", "menu", "activate", "activate"];
                if (JSON.stringify(app.calls) !== JSON.stringify(expected))
                    throw new Error("Tray actions changed: " + JSON.stringify(app.calls));
                grid.model = [];
                grid.forceLayout();
                if (grid.count !== 0)
                    throw new Error("Removed tray apps remain visible");
                grid.destroy();

                // Cold lazy-load with populated tray must stay open on the first toggle.
                root.trayModel = [app];
                ShellState.panel = "tray";
                root.livePanel = "tray";
                if (ShellState.panel !== "tray" || !trayLoader.item || !trayLoader.item.open || !trayLoader.item.visible)
                    throw new Error("Lazy-loaded tray panel closed during initial creation");

                // Emptying tray items while open must still close the panel.
                root.trayModel = [];
                if (ShellState.panel !== "")
                    throw new Error("Tray panel stayed open after the last tray app disappeared");

                // Unload and cold-open with no items: must close cleanly.
                root.livePanel = "";
                ShellState.panel = "tray";
                root.livePanel = "tray";
                if (ShellState.panel !== "")
                    throw new Error("Empty lazy-loaded tray panel stayed open");

                // Unload and cold-open again with items, then immediately switch away
                // before deferred focusApps() runs to verify teardown safety.
                root.livePanel = "";
                root.trayModel = [app];
                ShellState.panel = "tray";
                root.livePanel = "tray";
                if (ShellState.panel !== "tray" || !trayLoader.item || !trayLoader.item.open)
                    throw new Error("Reopened lazy-loaded tray panel failed on the first toggle");
                ShellState.panel = "calendar";
                root.livePanel = "calendar";
                finishTimer.start();
                return;
            } catch (error) {
                console.error("FAIL", error.message);
            }
            Qt.quit();
        }
    }

    Timer {
        id: finishTimer
        interval: 50
        onTriggered: {
            ShellState.close();
            console.log("PASS QML regression tests");
            Qt.quit();
        }
    }
}

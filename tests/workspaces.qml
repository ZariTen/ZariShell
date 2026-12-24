import QtQuick
import Quickshell
import "TestHelpers.js" as T

ShellRoot {
    Item { id: scene; width: 600; height: 200 }

    Timer {
        id: rowTest
        property var rowItem
        interval: 100
        function options(item) {
            var result = [];
            if (item.visible && item.modelData && item.modelData.value !== undefined && item.clicked !== undefined)
                result.push(item);
            (item.children || []).forEach(child => { result = result.concat(options(child)); });
            return result;
        }
        onTriggered: {
            try {
                var choice = options(rowItem).find(option => option.modelData.value === "diamonds");
                T.check(choice !== undefined, "workspace style must offer a nondefault choice");
                choice.clicked({ button: Qt.LeftButton });
                T.check(Settings.get("workspaceStyle", "") === "diamonds" && Theme.workspaceStyle === "diamonds", "settings choice must update the workspace style");
                Settings.resetKeys(["workspaceStyle"]);
                T.check(Theme.workspaceStyle === rowItem.modelData.def, "reset must restore the default workspace style");
                Settings.set("workspaceStyle", "diamonds");
                saveTest.start();
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
                Qt.quit();
            }
        }
    }

    Timer {
        id: saveTest
        interval: 600
        onTriggered: {
            console.log("PASS QML regression tests: workspace styles");
            Qt.quit();
        }
    }

    Timer {
        interval: 600
        running: true
        onTriggered: {
            try {
                if (Quickshell.env("ZARISHELL_TEST_RELOAD") === "1") {
                    T.check(Settings.get("workspaceStyle", "") === "diamonds" && Theme.workspaceStyle === "diamonds", "selected style must survive a shell restart");
                    T.check(Settings.get("workspaceTestUnrelated", "") === "preserved", "saving workspace style must preserve unrelated settings");
                    console.log("PASS QML regression tests: workspace styles");
                    Qt.quit();
                    return;
                }
                Settings.set("workspaceTestUnrelated", "preserved");
                Settings.set("reduceMotion", true);
                var component = Qt.createComponent(Qt.resolvedUrl("bar/WorkspaceButton.qml"));
                T.check(component.status === Component.Ready, component.errorString());
                var workspace = Qt.createQmlObject('import QtQuick; QtObject { property string name: "dev"; property bool active: true; property bool urgent: true; property var toplevels: ({ values: [{}] }); property int activations: 0; function activate() { activations++; } }', scene);
                var button = component.createObject(scene, { modelData: workspace });
                T.check(button !== null, "workspace button must load");
                var marker = T.findByName(button, "workspaceMarker");
                var label = T.findByName(button, "workspaceLabel");
                var urgency = T.findByName(button, "workspaceUrgency");
                ["dots", "numbers"].forEach(style => {
                    Settings.set("workspaceStyle", style);
                    var content = style === "numbers" ? label : marker;
                    T.check(content !== null && content.visible, "switching style must not hide the workspace: " + style);
                    if (style === "numbers")
                        T.check(label.text === "dev", "numbered mode must preserve custom workspace names");
                });
                T.check(urgency !== null && urgency.visible && urgency.opacity > 0, "urgent workspace must show a warning indicator");
                T.check(urgency.color.a > 0 && urgency.color.toString() === Theme.error.toString(), "urgency indicator must retain the semantic warning color");
                workspace.urgent = false;
                T.check(!urgency.visible, "cleared urgency must remove the warning indicator");
                button.clicked({ button: Qt.LeftButton });
                T.check(workspace.activations === 1, "clicking a workspace must activate it");
                console.log("PASS workspace activation and urgency regressions (" + Theme.currentId + ")");
                var panelComponent = Qt.createComponent(Qt.resolvedUrl("settings/SettingsPanel.qml"));
                T.check(panelComponent.status === Component.Ready, "settings panel must load: " + panelComponent.errorString());
                var panel = panelComponent.createObject(null);
                T.check(panel !== null, "settings panel must be created");
                var layoutSection = panel.sections.find(section => section.id === "layout");
                var styleRow = layoutSection.rows.find(row => row.key === "workspaceStyle");
                T.check(styleRow !== undefined, "layout settings must include workspace style");
                var rowComponent = Qt.createComponent(Qt.resolvedUrl("settings/SettingsRow.qml"));
                T.check(rowComponent.status === Component.Ready, "settings row must load: " + rowComponent.errorString());
                rowTest.rowItem = rowComponent.createObject(scene, { modelData: styleRow, width: 480 });
                T.check(rowTest.rowItem !== null, "workspace style row must be created");
                rowTest.start();
                return;
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }
}

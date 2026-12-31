import QtQuick
import Quickshell
import "TestHelpers.js" as T

ShellRoot {
    Item { id: scene }
    SettingsPanel { id: panel }

    function spec(key) {
        for (var section of panel.sections) {
            var found = section.rows.find(row => row.key === key);
            if (found) return found;
        }
        throw new Error("Missing setting: " + key);
    }

    Timer {
        interval: 100
        running: true
        onTriggered: {
            try {
                T.check(spec("barGap").available === false, "Docked bars must hide floating gap");
                Settings.set("barFloating", true);
                T.check(spec("barGap").available === true, "Floating bars must expose their gap");
                Settings.set("reduceMotion", true);
                T.check(spec("animationSpeed").available === false, "Reduced motion must hide animation speed");
                Settings.set("reduceMotion", false);
                T.check(spec("animationSpeed").available === true, "Animation speed must return when motion is enabled");
                T.check(spec("clipboardHistoryLimit").available === true, "Enabled clipboard history must expose max history size");
                Settings.set("clipboardHistory", false);
                T.check(spec("clipboardHistoryLimit").available === false, "Disabled clipboard history must hide max history size");
                Settings.set("clipboardHistory", true);
                T.check(spec("clipboardHistoryLimit").available === true, "Re-enabled clipboard history must restore max history size");

                var component = Qt.createComponent(Qt.resolvedUrl("settings/SettingsRow.qml"));
                T.check(component.status === Component.Ready, component.errorString());
                var accent = component.createObject(scene, {modelData: spec("accent"), width: 480});
                T.check(accent !== null, "Accent row must load");
                var custom = T.find(accent, item => item.accentSource === "custom");
                var wallpaper = T.find(accent, item => item.accentSource === "wallpaper");
                var theme = T.find(accent, item => item.accentSource === "theme");
                T.check(custom && wallpaper && theme, "All accent sources must be selectable");
                T.check(accent.accentMode === "theme", "Unset accent follows theme");
                custom.clicked({button: Qt.LeftButton});
                T.check(accent.accentMode === "custom" && /^#/.test(Settings.get("accent", "")), "Custom must seed a real color");
                T.check(accent.colorPickerOpen, "Custom must open color editing");
                wallpaper.clicked({button: Qt.LeftButton});
                T.check(Settings.get("accent", "") === "wallpaper" && !accent.colorPickerOpen, "Wallpaper must close custom editing");
                theme.clicked({button: Qt.LeftButton});
                T.check(Settings.values.accent === undefined && accent.accentMode === "theme", "Theme must remove the override");
                var restore = T.find(accent, item => item.codepoint === 0xF099B);
                T.check(restore && restore.visible && !restore.enabled, "Default values must show a disabled restore action");
                Settings.set("accent", "#aabbcc");
                T.check(restore.visible && restore.enabled, "Modified values must enable the restore action");
                restore.Accessible.pressAction();
                T.check(Settings.values.accent === undefined && restore.visible && !restore.enabled, "Accessible restore must remove the override and disable the action");
                ShellState.settingsSection = "layout";
                Settings.reset("barFloating");
                T.check(spec("barHeight").def === Theme.defaultBarHeight && Theme.barHeight === 34, "Default bar height must be compact (34px)");
                Settings.set("barHeight", 50);
                T.check(panel.sectionModified, "Section restore must include changed values");
                Settings.set("barHeight", spec("barHeight").def);
                T.check(!panel.sectionModified, "Returning manually to the default must clear section restore");
                var heightRow = component.createObject(scene, {modelData: spec("barHeight"), width: 480});
                var heightEditor = T.find(heightRow, item => typeof item.commitValue === "function");
                T.check(heightEditor, "Slider values must offer numeric editing");
                heightEditor.commitValue("51");
                T.check(Settings.get("barHeight", Theme.defaultBarHeight) === 51, "Typed pixels must update the setting");
                T.check(!heightEditor.commitValue("not a number") && Settings.get("barHeight", Theme.defaultBarHeight) === 51, "Invalid text must not change a setting");
                heightEditor.commitValue("999");
                T.check(Settings.get("barHeight", Theme.defaultBarHeight) === spec("barHeight").max, "Typed values must respect the slider range");
                heightEditor.startEditing();
                Settings.set("barHeight", 60);
                T.check(!heightEditor.editing, "A newer slider or reset value must cancel a pending numeric edit");
                Settings.reset("barHeight");
                var scaleRow = component.createObject(scene, {modelData: spec("scale"), width: 480});
                var scaleEditor = T.find(scaleRow, item => typeof item.commitValue === "function");
                scaleEditor.commitValue("113");
                T.check(Math.abs(Settings.get("scale", 1) - 1.15) < 0.000001, "Typed percentages must use slider units and steps");
                var clipLimitRow = component.createObject(scene, {modelData: spec("clipboardHistoryLimit"), width: 480});
                var clipLimitEditor = T.find(clipLimitRow, item => typeof item.commitValue === "function");
                var clipLimitSlider = T.find(clipLimitRow, item => typeof item.thumbX === "function");
                T.check(clipLimitRow && clipLimitEditor && clipLimitSlider, "Clipboard history size row must load");
                T.check(clipLimitEditor.displayText === "80 items", "Default clipboard limit must display as 80 items");
                T.check(clipLimitEditor.commitValue("1") && Settings.clipboardHistoryLimit === 1 && clipLimitEditor.displayText === "1 item", "Limit 1 must format singular item");
                T.check(clipLimitEditor.commitValue("321") && Settings.clipboardHistoryLimit === 321 && clipLimitEditor.displayText === "321 items", "Any typed number up to 999 must be preserved");
                T.check(clipLimitEditor.commitValue("999") && Settings.clipboardHistoryLimit === 999 && clipLimitEditor.displayText === "999 items", "Maximum typed limit 999 must be accepted");
                T.check(clipLimitEditor.commitValue("1500") && Settings.get("clipboardHistoryLimit", 80) === 999, "Typed limit above 999 must clamp to 999");
                T.check(clipLimitEditor.commitValue("0") && Settings.get("clipboardHistoryLimit", 80) === 1, "Typed limit below 1 must clamp to 1");
                T.check(!clipLimitEditor.commitValue("abc") && Settings.get("clipboardHistoryLimit", 80) === 1, "Invalid text must not change clipboard limit");
                clipLimitSlider.moved(0.5);
                T.check(Settings.clipboardHistoryLimit === 500 && clipLimitSlider.pendingValue === -1, "Non-drag slider move must commit immediately even with onRelease");
                Settings.reset("clipboardHistoryLimit");
                T.check(Settings.clipboardHistoryLimit === 80 && clipLimitEditor.displayText === "80 items", "Resetting clipboard limit must restore default 80");
                var groupComponent = Qt.createComponent(Qt.resolvedUrl("settings/SettingsGroup.qml"));
                var group = groupComponent.createObject(scene, {rows: [spec("spacing")], width: 480});
                var spacingEditor = T.find(group, item => typeof item.commitValue === "function");
                T.check(group && spacingEditor, "Grouped numeric controls must load");
                spacingEditor.startEditing();
                group.cancelEdits();
                T.check(!spacingEditor.editing, "Cancelling a group must close every numeric edit");
                console.log("PASS QML regression tests: dependent controls, accent, restore and numeric editing");
            } catch(error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }
}

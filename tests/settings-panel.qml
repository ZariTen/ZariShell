import QtQuick
import Quickshell
import "TestHelpers.js" as T

ShellRoot {
    id: root

    SettingsPanel { id: settingsPanel }

    Timer {
        interval: 200
        running: true
        onTriggered: {
            try {
                Settings.set("reduceMotion", true);
                ShellState.panel = "settings";

                // Verify all expected sections exist and contain every setting key once.
                var expectedSections = ["appearance", "bar", "display", "sysmon", "desktop", "about"];
                T.check(JSON.stringify(settingsPanel.sections.map(s => s.id)) === JSON.stringify(expectedSections),
                    "Unexpected Settings sections: " + JSON.stringify(settingsPanel.sections.map(s => s.id)));

                var expectedKeys = [
                    "accent", "radius", "panelOpacity", "dim",
                    "barPosition", "barStyle", "barFloating", "barGap", "barHeight", "barOpacity", "workspaceStyle", "workspaceBoxNumbers",
                    "scale", "spacing", "panelWidth", "iconSize", "font", "fontSize", "reduceMotion", "animationSpeed",
                    "sysmonShowCpu", "sysmonShowMemory", "sysmonShowGpu", "sysmonShowGpuMemory", "sysmonShowDisks", "sysmonShowTemperatures",
                    "clipboardHistory", "clipboardHistoryLimit", "avatarSize"
                ];
                var seenKeys = {};
                var allKeys = [];
                settingsPanel.sections.forEach(sec => {
                    settingsPanel.sectionRows(sec).forEach(row => {
                        T.check(!seenKeys[row.key], "Duplicate setting key in SettingsPanel: " + row.key);
                        seenKeys[row.key] = true;
                        allKeys.push(row.key);
                    });
                });
                expectedKeys.forEach(key => {
                    T.check(seenKeys[key], "Missing setting key in redesigned SettingsPanel: " + key);
                });
                T.check(allKeys.length === expectedKeys.length, "Unexpected setting count: " + allKeys.length);

                // Verify section aliases remain backwards compatible.
                var aliases = [
                    ["theme", "appearance"],
                    ["layout", "bar"],
                    ["text", "display"],
                    ["motion", "display"],
                    ["privacy", "desktop"]
                ];
                aliases.forEach(pair => {
                    ShellState.settingsSection = pair[0];
                    T.check(settingsPanel.currentSection.id === pair[1],
                        "Alias " + pair[0] + " must resolve to " + pair[1] + ", got " + settingsPanel.currentSection.id);
                });

                // Visit every section to ensure zero binding loops or layout warnings.
                expectedSections.forEach(id => {
                    ShellState.settingsSection = id;
                    T.check(settingsPanel.currentSection.id === id, "Failed to switch to section " + id);
                });

                // Appearance must show the inline theme gallery by default.
                ShellState.settingsSection = "appearance";
                var gallery = T.findByName(settingsPanel.window, "themeGallery");
                T.check(gallery && gallery.visible, "Theme gallery must be visible in Appearance");

                // Verify cross-section search filtering and empty state.
                settingsPanel.searchQuery = "avatar";
                T.check(settingsPanel.searchActive && !settingsPanel.noSearchResults, "Search for 'avatar' must match");
                T.check(settingsPanel.searchGroups.length === 1 && settingsPanel.searchGroups[0].rows[0].key === "avatarSize",
                    "Search for 'avatar' must return avatarSize");

                settingsPanel.searchQuery = "opacity";
                var opacityKeys = [];
                settingsPanel.searchGroups.forEach(g => g.rows.forEach(r => opacityKeys.push(r.key)));
                T.check(opacityKeys.indexOf("panelOpacity") >= 0 && opacityKeys.indexOf("barOpacity") >= 0 && opacityKeys.indexOf("dim") >= 0,
                    "Search for 'opacity' must span Appearance and Bar sections");

                settingsPanel.searchQuery = "theme";
                T.check(settingsPanel.showThemeGallery, "Search for 'theme' must reveal theme gallery");

                settingsPanel.searchQuery = "zzzz-no-match";
                T.check(settingsPanel.noSearchResults, "Unmatched search must trigger empty state");

                settingsPanel.clearSearch();
                T.check(!settingsPanel.searchActive, "clearSearch must exit search mode");

                // Verify reactive availability and modified/reset flow.
                var barSec = settingsPanel.sections.find(s => s.id === "bar");
                var wsStyleRow = settingsPanel.sectionRows(barSec).find(r => r.key === "workspaceStyle");
                var boxNumbersRow = settingsPanel.sectionRows(barSec).find(r => r.key === "workspaceBoxNumbers");
                T.check(wsStyleRow && wsStyleRow.choices.some(c => c.value === "boxes"), "workspaceStyle must offer boxes choice");
                T.check(boxNumbersRow && !settingsPanel.isRowAvailable(boxNumbersRow), "workspaceBoxNumbers must hide unless workspaceStyle is boxes");
                Settings.set("workspaceStyle", "boxes");
                T.check(settingsPanel.isRowAvailable(boxNumbersRow), "workspaceBoxNumbers must show when workspaceStyle is boxes");
                var barGapRow = settingsPanel.sectionRows(barSec).find(r => r.key === "barGap");
                T.check(!settingsPanel.isRowAvailable(barGapRow), "barGap must hide when barFloating is false");
                Settings.set("barFloating", true);
                T.check(settingsPanel.isRowAvailable(barGapRow), "barGap must show when barFloating is true");
                T.check(settingsPanel.isSectionModified(barSec), "Bar section must report modified");
                Settings.resetKeys(settingsPanel.sectionKeys(barSec));
                T.check(!settingsPanel.isSectionModified(barSec), "Resetting Bar section must clear modified state");
                T.check(!settingsPanel.isRowAvailable(boxNumbersRow), "workspaceBoxNumbers must hide after resetting Bar section");

                // Verify Settings sliders pass wheel events through instead of changing values on scroll.
                ShellState.settingsSection = "appearance";
                var settingsSlider = T.find(settingsPanel.window, node => node.hasOwnProperty("passWheel") && node.hasOwnProperty("thumbX"));
                T.check(settingsSlider !== null && settingsSlider.passWheel === true, "Settings sliders must pass wheel events to Flickable");

                ShellState.close();
                console.log("PASS QML regression tests: redesigned settings panel");
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }
}

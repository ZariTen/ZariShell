import QtQuick
import Quickshell
import "TestHelpers.js" as T

ShellRoot {
    id: root

    Bar { id: bar }

    QtObject {
        id: mockPlayer
        property bool isPlaying: true
        property string trackTitle: "Track Title"
        property string identity: "Browser"
        property string trackArtUrl: ""
        property bool canTogglePlaying: true
        property bool canGoNext: true
        function togglePlaying() {}
        function next() {}
    }

    property var barWindow: null
    property var mediaButton: null
    property var clockButton: null
    property var clockTime: null
    property var clockDate: null
    property var framedTray: null
    property int phase: 0
    property int attempts: 0

    function assertInsideBar(item, label) {
        T.check(item !== null && item.visible, label + " must be visible");
        T.check(item.height <= Theme.barHeight, label + " height (" + item.height + ") exceeded barHeight (" + Theme.barHeight + ")");
        var topLeft = item.mapToItem(barWindow.contentItem, 0, 0);
        T.check(topLeft.y >= Theme.barMargin - 0.5, label + " top (" + topLeft.y + ") escaped top of bar");
        T.check(topLeft.y + item.height <= Theme.barMargin + Theme.barHeight + 0.5, label + " bottom (" + (topLeft.y + item.height) + ") escaped bottom of bar (" + (Theme.barMargin + Theme.barHeight) + ")");
    }

    function assertClockStacked(label) {
        T.check(clockTime && clockDate, label + ": clock labels must exist");
        var timeTop = clockTime.mapToItem(clockButton, 0, 0).y;
        var dateTop = clockDate.mapToItem(clockButton, 0, 0).y;
        T.check(dateTop > timeTop, label + ": date must stay stacked below time (" + timeTop + " vs " + dateTop + ")");
        assertInsideBar(clockTime, label + " clockTime");
        assertInsideBar(clockDate, label + " clockDate");
    }

    Timer {
        interval: 60
        running: true
        repeat: true
        onTriggered: {
            try {
                T.check(++attempts < 60, "Timed out in bar height regression phase " + phase);

                if (phase === 0) {
                    barWindow = bar.windows[0];
                    if (!barWindow)
                        return;
                    mediaButton = T.find(barWindow.contentItem, item => typeof item.maxTitleWidth === "number" && typeof item.titleText === "string");
                    clockButton = T.findByName(barWindow.contentItem, "barClock");
                    clockTime = T.findByName(clockButton, "barClockTime");
                    clockDate = T.findByName(clockButton, "barClockDate");
                    framedTray = T.find(barWindow.contentItem, item => item.framed === true && item.padding !== undefined && item.padding > 0);
                    T.check(mediaButton && clockButton && clockTime && clockDate && framedTray, "Bar must expose media button, stacked clock, and framed tray");
                    mediaButton.player = mockPlayer;
                    phase = 1;
                } else if (phase === 1) {
                    // Default compact 34px bar: full 16px icons, stacked clock, everything contained.
                    T.check(Theme.defaultBarHeight === 34 && Theme.barHeight === 34, "Default bar height must be 34px, got " + Theme.barHeight);
                    T.check(Theme.barIconSize === 16, "Default 34px bar must preserve 16px icon size, got " + Theme.barIconSize);
                    T.check(Theme.barItemHeight === 26 && Theme.barTrayHeight === 28 && Theme.barTrayItemHeight === 24, "Unexpected default bar control heights");
                    assertClockStacked("default 34px bar");
                    assertInsideBar(mediaButton, "default mediaButton");
                    assertInsideBar(clockButton, "default clockButton");
                    assertInsideBar(framedTray, "default framedTray");
                    T.check(mediaButton.artSize === 20, "Default 34px bar media art must be 20px, got " + mediaButton.artSize);

                    // Minimum slider height (28px): stays contained with readable icons and stacked clock.
                    Settings.set("barHeight", 28);
                    phase = 2;
                } else if (phase === 2) {
                    T.check(Theme.barHeight === 28, "barHeight setting must apply 28px");
                    T.check(Theme.barIconSize >= 12, "Minimum 28px bar must keep icons >= 12px, got " + Theme.barIconSize);
                    assertClockStacked("28px bar");
                    assertInsideBar(mediaButton, "28px mediaButton");
                    assertInsideBar(clockButton, "28px clockButton");
                    assertInsideBar(framedTray, "28px framedTray");

                    // Tall bar (42px): full-size stacked clock and 24px media art.
                    Settings.set("barHeight", 42);
                    phase = 3;
                } else {
                    T.check(Theme.barHeight === 42, "barHeight setting must apply 42px");
                    T.check(Theme.barIconSize === 16, "42px bar must keep 16px icons");
                    T.check(clockButton.timeSize === Theme.fontBody && clockButton.dateSize === Theme.fontSmall, "42px bar must use full clock font sizes");
                    assertClockStacked("42px bar");
                    T.check(mediaButton.artSize === 24, "42px bar media art must be 24px, got " + mediaButton.artSize);
                    assertInsideBar(mediaButton, "42px mediaButton");
                    assertInsideBar(clockButton, "42px clockButton");
                    assertInsideBar(framedTray, "42px framedTray");

                    Settings.reset("barHeight");
                    console.log("PASS QML regression tests: compact default bar height and responsive controls");
                    Qt.quit();
                }
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
                Qt.exit(1);
            }
        }
    }
}

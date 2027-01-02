import QtQuick
import Quickshell
import "TestHelpers.js" as T

ShellRoot {
    id: root

    Bar { id: barScope }
    SettingsPanel { id: settingsPanel }
    DropPanel {
        id: rightDrop
        name: "testright"
        align: "right"
        cardWidth: 320
        Item {
            implicitWidth: 280
            implicitHeight: 160

            WorkspaceButton {
                id: liveWsBtn
                modelData: liveWorkspace
            }
        }
    }
    DropPanel { id: centerDrop; name: "testcenter"; align: "center"; cardWidth: 300; Item { implicitWidth: 260; implicitHeight: 120 } }
    DropPanel { id: anchoredDrop; name: "testanchor"; anchorCenter: 400; cardWidth: 240; Item { implicitWidth: 200; implicitHeight: 100 } }
    DropPanel { id: centeredDrop; name: "testcentered"; centered: true; cardWidth: 360; Item { implicitWidth: 300; implicitHeight: 140 } }

    QtObject {
        id: fakePlayer
        property string trackTitle: "Very Long Song Title For Horizontal Mode"
        property string identity: "Music"
        property string trackArtUrl: ""
        property bool isPlaying: true
        property bool canTogglePlaying: true
        property bool canGoNext: true
        function togglePlaying() {}
        function next() {}
    }

    QtObject {
        id: fakeWorkspace
        property int id: 1
        property string name: "10"
        property bool active: true
        property bool urgent: false
        property int activations: 0
        property var toplevels: ({ values: [{}] })
        function activate() { activations += 1; }
    }

    QtObject {
        id: liveWorkspace
        property int id: 2
        property string name: "2"
        property bool active: true
        property bool urgent: false
        property var toplevels: ({ values: [
            { wayland: { appId: "firefox" } },
            { wayland: { appId: "kitty" } },
            { lastIpcObject: { class: "code" } }
        ] })
        function activate() {}
    }

    Item {
        id: widgetHost
        width: 400
        height: 400

        BarMediaButton {
            id: mediaBtn
            player: fakePlayer
        }

        WorkspaceButton {
            id: wsBtn
            modelData: fakeWorkspace
        }

        ThemePreview {
            id: themePreview
            spec: Theme.spec
        }
    }

    readonly property var positions: ["top", "bottom", "left", "right", "top"]
    property int step: 0

    function checkEdgeState(pos) {
        var vertical = pos === "left" || pos === "right";
        T.check(Theme.barPosition === pos, "Expected barPosition=" + pos + ", got " + Theme.barPosition);
        T.check(Theme.barVertical === vertical, "barVertical mismatch for " + pos);
        T.check(Theme.barInsetTop === (pos === "top" ? Theme.barSpace : 0), "barInsetTop mismatch for " + pos);
        T.check(Theme.barInsetBottom === (pos === "bottom" ? Theme.barSpace : 0), "barInsetBottom mismatch for " + pos);
        T.check(Theme.barInsetLeft === (pos === "left" ? Theme.barSpace : 0), "barInsetLeft mismatch for " + pos);
        T.check(Theme.barInsetRight === (pos === "right" ? Theme.barSpace : 0), "barInsetRight mismatch for " + pos);

        T.check(barScope.windows.length > 0, "Bar must instantiate at least one window");
        var win = barScope.windows[0];
        T.check(win.anchors.top === (pos !== "bottom"), "anchors.top mismatch for " + pos);
        T.check(win.anchors.bottom === (pos !== "top"), "anchors.bottom mismatch for " + pos);
        T.check(win.anchors.left === (pos !== "right"), "anchors.left mismatch for " + pos);
        T.check(win.anchors.right === (pos !== "left"), "anchors.right mismatch for " + pos);
        T.check(win.exclusiveZone === Theme.barSpace, "exclusiveZone mismatch for " + pos);

        if (vertical) {
            T.check(win.implicitWidth === Theme.barSpace + Theme.shadowRoom, "vertical implicitWidth mismatch for " + pos);
            T.check(win.width === Theme.barSpace + Theme.shadowRoom, "vertical realized width mismatch for " + pos + " (got " + win.width + ")");
            T.check(win.height > win.width, "vertical bar must be taller than wide for " + pos + " (" + win.width + "x" + win.height + ")");
        } else {
            T.check(win.implicitHeight === Theme.barSpace + Theme.shadowRoom, "horizontal implicitHeight mismatch for " + pos);
            T.check(win.height === Theme.barSpace + Theme.shadowRoom, "horizontal realized height mismatch for " + pos + " (got " + win.height + ")");
            T.check(win.width > win.height, "horizontal bar must be wider than tall for " + pos + " (" + win.width + "x" + win.height + ")");
        }

        var band = T.findByName(win, "barBand");
        var strip = T.findByName(win, "barStrip");
        var clock = T.findByName(win, "barClock");
        var clockMinutes = T.findByName(win, "barClockMinutes");
        T.check(band && strip && clock && clockMinutes, "Missing bar child items for " + pos);

        if (pos === "top") {
            T.check(band.y === 0 && band.height === Theme.barSpace, "top band geometry mismatch");
            T.check(strip.y === Theme.barMargin && strip.height === Theme.barHeight, "top strip geometry mismatch");
            T.check(strip.attachedTop && !strip.attachedBottom && strip.attachedLeft && strip.attachedRight, "top strip attachment mismatch");
        } else if (pos === "bottom") {
            T.check(band.y === win.height - Theme.barSpace && band.height === Theme.barSpace, "bottom band geometry mismatch");
            T.check(strip.y === win.height - Theme.barMargin - Theme.barHeight && strip.height === Theme.barHeight, "bottom strip geometry mismatch");
            T.check(!strip.attachedTop && strip.attachedBottom && strip.attachedLeft && strip.attachedRight, "bottom strip attachment mismatch");
        } else if (pos === "left") {
            T.check(band.x === 0 && band.width === Theme.barSpace, "left band geometry mismatch");
            T.check(strip.x === Theme.barMargin && strip.width === Theme.barHeight, "left strip geometry mismatch");
            T.check(strip.attachedTop && strip.attachedBottom && strip.attachedLeft && !strip.attachedRight, "left strip attachment mismatch");
        } else if (pos === "right") {
            T.check(band.x === win.width - Theme.barSpace && band.width === Theme.barSpace, "right band geometry mismatch");
            T.check(strip.x === win.width - Theme.barMargin - Theme.barHeight && strip.width === Theme.barHeight, "right strip geometry mismatch");
            T.check(strip.attachedTop && strip.attachedBottom && !strip.attachedLeft && strip.attachedRight, "right strip attachment mismatch");
        }

        if (vertical) {
            T.check(clock.implicitWidth === Theme.barTrayHeight, "vertical clock must fit barTrayHeight width");
            T.check(clock.implicitWidth <= strip.width, "vertical clock must fit inside strip width");
            T.check(clockMinutes.visible, "vertical clock must stack minutes below hours");
            T.check(mediaBtn.implicitWidth === Theme.barTrayHeight && mediaBtn.implicitHeight === Theme.barTrayHeight, "vertical media button must be compact square");
        } else {
            T.check(!clockMinutes.visible, "horizontal clock must not show stacked minutes row");
            T.check(mediaBtn.implicitWidth > Theme.barTrayHeight, "horizontal media button must include title width");
        }

        // Verify workspace pill, numbered, and boxes styles in both orientations.
        Settings.set("workspaceStyle", "numbers");
        T.check(wsBtn.implicitWidth <= (vertical ? Theme.barItemHeight : 200), "numbered workspace width mismatch for " + pos);
        T.check(!wsBtn.framed, "non-boxes workspace button must not be framed for " + pos);
        Settings.set("workspaceStyle", "pills");
        var marker = T.findByName(wsBtn, "workspaceMarker");
        T.check(marker !== null, "Workspace marker must exist");
        if (vertical)
            T.check(marker.height > marker.width, "vertical pills workspace marker must be vertical");
        else
            T.check(marker.width > marker.height, "horizontal pills workspace marker must be horizontal");

        Settings.set("workspaceBoxNumbers", false);
        Settings.set("workspaceStyle", "boxes");
        var boxContent = T.findByName(wsBtn, "workspaceBoxContent");
        var boxLabel = T.findByName(wsBtn, "workspaceBoxLabel");
        var barWindowList = T.findByName(win, "barWindowList");
        T.check(boxContent !== null && boxLabel !== null, "Workspace box items must exist for " + pos);
        T.check(barWindowList !== null && !barWindowList.visible, "BarWindowList must hide in boxes mode for " + pos);
        T.check(Theme.workspaceBoxes && wsBtn.framed && !wsBtn.restyleContent, "Boxes workspace button state mismatch for " + pos);
        T.check(!marker.visible && !boxLabel.visible, "Boxes mode without numbers must hide marker and label for " + pos);

        fakeWorkspace.toplevels = { values: [] };
        T.check(wsBtn.implicitWidth === Theme.barItemHeight && wsBtn.implicitHeight === Theme.barItemHeight,
            "Empty workspace box must match barItemHeight for " + pos);

        fakeWorkspace.toplevels = { values: [{ wayland: { appId: "firefox" } }] };
        var oneExtent = vertical ? wsBtn.implicitHeight : wsBtn.implicitWidth;

        fakeWorkspace.toplevels = { values: [
            { wayland: { appId: "firefox" } },
            { wayland: { appId: "kitty" } },
            { lastIpcObject: { class: "code" } }
        ] };
        var boxApps = T.findByName(wsBtn, "workspaceBoxApps");
        T.check(boxApps !== null, "Workspace box apps repeater must exist for " + pos);
        var threeExtent = vertical ? wsBtn.implicitHeight : wsBtn.implicitWidth;
        var expectedIconsSpan = wsBtn.boxIconSize * 3 + wsBtn.boxSpacing * 2;
        var boxDebug = " (count=" + boxApps.count + ", toplevels=" + wsBtn.toplevels.length + ", one=" + oneExtent + ", three=" + threeExtent + ", content=" + wsBtn.boxContentWidth + "x" + wsBtn.boxContentHeight + ", expected=" + expectedIconsSpan + ")";
        T.check(boxApps.count === 3, "Workspace box must instantiate 3 app icons for " + pos + boxDebug);
        if (vertical) {
            T.check(wsBtn.implicitWidth === Theme.barItemHeight, "Vertical boxes width must stay barItemHeight for " + pos + boxDebug);
            T.check(threeExtent > oneExtent, "Vertical boxes must grow vertically with open apps for " + pos + boxDebug);
            T.check(wsBtn.boxContentHeight === expectedIconsSpan, "Vertical boxes icons must stay stacked in one column for " + pos + boxDebug);
            T.check(threeExtent === Math.max(Theme.barItemHeight, expectedIconsSpan + wsBtn.boxPadding * 2), "Vertical boxes height mismatch for " + pos + boxDebug);
        } else {
            T.check(wsBtn.implicitHeight === Theme.barItemHeight, "Horizontal boxes height must stay barItemHeight for " + pos + boxDebug);
            T.check(threeExtent > oneExtent, "Horizontal boxes must grow horizontally with open apps for " + pos + boxDebug);
            T.check(wsBtn.boxContentWidth === expectedIconsSpan, "Horizontal boxes icons must stay side by side in one row for " + pos + boxDebug);
            T.check(threeExtent === Math.max(Theme.barItemHeight, expectedIconsSpan + wsBtn.boxPadding * 2), "Horizontal boxes width mismatch for " + pos + boxDebug);
        }

        Settings.set("workspaceBoxNumbers", true);
        T.check(boxLabel.visible, "Workspace box label must show when workspaceBoxNumbers is enabled for " + pos);
        var withNumbersExtent = vertical ? wsBtn.implicitHeight : wsBtn.implicitWidth;
        T.check(withNumbersExtent > threeExtent, "Workspace box must grow when workspace number is shown for " + pos);

        var prevActivations = fakeWorkspace.activations;
        wsBtn.activate();
        T.check(fakeWorkspace.activations === prevActivations + 1, "Activating workspace box must switch to workspace for " + pos);

        Settings.set("workspaceBoxNumbers", false);
        fakeWorkspace.toplevels = { values: [{}] };

        // Verify SettingsPanel bar section labels and ThemePreview sync.
        var barSection = settingsPanel.sections.find(s => s.id === "bar");
        T.check(barSection !== undefined, "Settings bar section must exist");
        var barRows = settingsPanel.sectionRows(barSection);
        var posRow = barRows.find(r => r.key === "barPosition");
        var heightRow = barRows.find(r => r.key === "barHeight");
        T.check(posRow && posRow.choices.length === 4, "barPosition row must offer 4 edges");
        T.check(heightRow && (vertical ? heightRow.verticalLabel : heightRow.label) === (vertical ? "Bar width" : "Bar height"), "barHeight label mismatch for " + pos);
        T.check(themePreview.barPosition === pos && themePreview.barVertical === vertical, "ThemePreview must track barPosition");

        // Verify DropPanel rest coordinates against each bar edge.
        var rightCard = T.findByName(rightDrop, "dropPanelCard");
        var centerCard = T.findByName(centerDrop, "dropPanelCard");
        var anchoredCard = T.findByName(anchoredDrop, "dropPanelCard");
        var centeredCard = T.findByName(centeredDrop, "dropPanelCard");
        T.check(rightCard && centerCard && anchoredCard && centeredCard, "DropPanel cards must exist");

        var bw = rightCard.boundsWidth;
        var bh = rightCard.boundsHeight;
        T.check(bw > 0 && bh > 0, "DropPanel bounds must be positive");

        if (pos === "top") {
            T.check(rightCard.restY === Theme.barSpace + Theme.gap, "top DropPanel restY mismatch");
            T.check(Math.abs(rightCard.restX - (bw - rightCard.width - Theme.gap)) < 1, "top right DropPanel restX mismatch");
            T.check(Math.abs(centerCard.restX - (bw - centerCard.width) / 2) < 1, "top center DropPanel restX mismatch");
            T.check(Math.abs(anchoredCard.restX - (400 - anchoredCard.width / 2)) < 1, "top anchored DropPanel restX mismatch");
        } else if (pos === "bottom") {
            T.check(Math.abs(rightCard.restY - (bh - Theme.barSpace - Theme.gap - rightCard.height)) < 1, "bottom DropPanel restY mismatch");
            T.check(Math.abs(rightCard.restX - (bw - rightCard.width - Theme.gap)) < 1, "bottom right DropPanel restX mismatch");
            T.check(Math.abs(anchoredCard.restX - (400 - anchoredCard.width / 2)) < 1, "bottom anchored DropPanel restX mismatch");
        } else if (pos === "left") {
            T.check(rightCard.restX === Theme.barSpace + Theme.gap, "left DropPanel restX mismatch");
            T.check(Math.abs(rightCard.restY - (bh - rightCard.height - Theme.gap)) < 1, "left bottom-aligned DropPanel restY mismatch");
            T.check(Math.abs(centerCard.restY - (bh - centerCard.height) / 2) < 1, "left center DropPanel restY mismatch");
            T.check(Math.abs(anchoredCard.restY - (400 - anchoredCard.height / 2)) < 1, "left anchored DropPanel restY mismatch");
        } else if (pos === "right") {
            T.check(Math.abs(rightCard.restX - (bw - Theme.barSpace - Theme.gap - rightCard.width)) < 1, "right DropPanel restX mismatch");
            T.check(Math.abs(rightCard.restY - (bh - rightCard.height - Theme.gap)) < 1, "right bottom-aligned DropPanel restY mismatch");
            T.check(Math.abs(centerCard.restY - (bh - centerCard.height) / 2) < 1, "right center DropPanel restY mismatch");
            T.check(Math.abs(anchoredCard.restY - (400 - anchoredCard.height / 2)) < 1, "right anchored DropPanel restY mismatch");
        }
        T.check(Math.abs(centeredCard.restX - (bw - centeredCard.width) / 2) < 1, "centered DropPanel restX must stay centered for " + pos);
        T.check(Math.abs(centeredCard.restY - (bh - centeredCard.height) / 2) < 1, "centered DropPanel restY must stay centered for " + pos);
    }

    Timer {
        id: runner
        interval: 150
        running: true
        onTriggered: {
            try {
                if (root.step === 0) {
                    Settings.set("reduceMotion", true);
                    Settings.set("barFloating", false);
                    Settings.set("barStyle", "full");

                    // Validate invalid barPosition fallback.
                    Settings.set("barPosition", "diagonal");
                    T.check(Theme.barPosition === "top", "Invalid barPosition must fall back to top");

                    // Validate ClockFormat vertical helpers.
                    var sample = new Date(2027, 0, 2, 14, 5, 0);
                    Settings.set("clockFormat", "HH:mm");
                    var parts24 = ClockFormat.timeParts(sample, Qt.locale("en_US"));
                    T.check(parts24.primary === "14" && parts24.secondary === "05" && parts24.suffix === "", "24h timeParts mismatch: " + JSON.stringify(parts24));
                    Settings.set("clockFormat", "h:mm AP");
                    var parts12 = ClockFormat.timeParts(sample, Qt.locale("en_US"));
                    T.check(parts12.primary === "2" && parts12.secondary === "05" && parts12.suffix.toUpperCase() === "PM", "12h timeParts mismatch: " + JSON.stringify(parts12));
                    Settings.set("dateFormat", "dd/MM/yyyy");
                    T.check(ClockFormat.compactDate(sample, Qt.locale("en_US")) === "02/01", "compactDate dd/MM/yyyy mismatch");
                    Settings.set("dateFormat", "yyyy-MM-dd");
                    T.check(ClockFormat.compactDate(sample, Qt.locale("en_US")) === "01-02", "compactDate yyyy-MM-dd mismatch");
                    Settings.resetKeys(["clockFormat", "dateFormat"]);

                    // Open one DropPanel briefly so window geometry is realized by Wayland.
                    ShellState.panel = "testright";
                    Settings.set("barPosition", root.positions[0]);
                    root.step = 1;
                    runner.restart();
                    return;
                }

                var currentPos = root.positions[root.step - 1];
                root.checkEdgeState(currentPos);

                if (root.step < root.positions.length) {
                    Settings.set("barPosition", root.positions[root.step]);
                    root.step += 1;
                    runner.restart();
                    return;
                }

                // Verify polished GridLayout coordinates inside the realized window for horizontal & vertical boxes.
                Settings.set("barPosition", "top");
                Settings.set("barStyle", "full");
                Settings.set("barFloating", false);
                Settings.set("barHeight", 34);
                Settings.set("workspaceStyle", "boxes");
                Settings.set("workspaceBoxNumbers", true);
                verifyBoxesHorizontal.start();
                return;
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }

    Timer {
        id: verifyBoxesHorizontal
        interval: 150
        onTriggered: {
            try {
                var boxApps = T.findByName(liveWsBtn, "workspaceBoxApps");
                var boxLabel = T.findByName(liveWsBtn, "workspaceBoxLabel");
                T.check(boxApps && boxApps.count === 3 && boxLabel && boxLabel.visible, "Realized horizontal box must show label and 3 icons");
                var icon0 = boxApps.itemAt(0);
                var icon1 = boxApps.itemAt(1);
                var icon2 = boxApps.itemAt(2);
                T.check(icon0 && icon1 && icon2, "Realized horizontal box icon delegates must exist");
                T.check(boxLabel.x < icon0.x && icon0.x < icon1.x && icon1.x < icon2.x,
                    "Horizontal box items must be side by side (x=" + boxLabel.x + "," + icon0.x + "," + icon1.x + "," + icon2.x + ")");
                T.check(icon0.y === icon1.y && icon1.y === icon2.y,
                    "Horizontal box icons must stay on one row (y=" + icon0.y + "," + icon1.y + "," + icon2.y + ")");

                // Also test pills + floating + boxes on a vertical edge without warnings.
                Settings.set("barPosition", "left");
                Settings.set("barStyle", "pills");
                Settings.set("barFloating", true);
                Settings.set("barHeight", 28);
                verifyFloatingVertical.start();
                return;
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }

    Timer {
        id: verifyFloatingVertical
        interval: 150
        onTriggered: {
            try {
                var win = barScope.windows[0];
                var strip = T.findByName(win, "barStrip");
                var clock = T.findByName(win, "barClock");
                T.check(Theme.barPosition === "left" && Theme.barPills && Theme.barFloating, "Floating vertical pills state mismatch");
                T.check(!strip.visible, "Full strip must be hidden in pills mode");
                T.check(win.width === Theme.barSpace + Theme.shadowRoom, "Floating vertical bar width mismatch");
                T.check(clock.implicitWidth <= Theme.barHeight, "Compact 28px vertical clock must fit bar width");

                var boxApps = T.findByName(liveWsBtn, "workspaceBoxApps");
                var boxLabel = T.findByName(liveWsBtn, "workspaceBoxLabel");
                var icon0 = boxApps.itemAt(0);
                var icon1 = boxApps.itemAt(1);
                var icon2 = boxApps.itemAt(2);
                T.check(boxLabel.y < icon0.y && icon0.y < icon1.y && icon1.y < icon2.y,
                    "Vertical box items must stack in one column (y=" + boxLabel.y + "," + icon0.y + "," + icon1.y + "," + icon2.y + ")");
                T.check(icon0.x === icon1.x && icon1.x === icon2.x,
                    "Vertical box icons must stay aligned in one column (x=" + icon0.x + "," + icon1.x + "," + icon2.x + ")");

                ShellState.close();
                console.log("PASS QML regression tests: bar position top/bottom/left/right");
            } catch (error) {
                console.error("FAIL QML regression tests: " + error.message);
            }
            Qt.quit();
        }
    }
}

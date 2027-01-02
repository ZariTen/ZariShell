import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets
import qs

// Centered modal list panel for the app launcher, clipboard history, and window switcher.
Scope {
    id: root

    // -- State and derived properties ---------------------------------------
    property string query: ""
    readonly property var clipIds: ClipboardHistory.ids
    readonly property var clipPreviews: ClipboardHistory.previews

    // Launch-frequency ranking: {desktopEntryId: count} in $XDG_STATE_HOME/quickshell/launches.json.
    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/quickshell"
    property var launchCounts: ({})
    // Sorting uses a snapshot taken when the launcher opens, so recording a
    // launch never reorders the list underneath the item being activated.
    property var rankCounts: ({})
    // Last pointer position in scene coordinates; hover only selects when the
    // pointer actually moves, not when the list scrolls under a still cursor.
    property point lastPointer: Qt.point(-1, -1)

    readonly property bool listPanel: ShellState.panel === "launcher" || ShellState.panel === "clipboard" || ShellState.panel === "switcher"
    property bool mounted: listPanel
    // Remember the last list panel so contents stay put during the exit animation.
    property string mode: "launcher"

    // Header glyph, header title and search placeholder for each mode.
    readonly property var modeLabels: ({
        launcher: { glyph: Icons.nixos, title: qsTr("All Programs"), placeholder: qsTr("Search programs or calculate (= for functions and units)") },
        clipboard: { glyph: Icons.clipboard, title: qsTr("Clipboard history"), placeholder: qsTr("Search clipboard") },
        switcher: { glyph: Icons.application, title: qsTr("Switch window"), placeholder: qsTr("Search windows") }
    })
    readonly property var currentLabels: modeLabels[mode] || modeLabels.launcher

    readonly property var apps: root.mounted && root.mode === "launcher"
        ? OverlayLogic.filterApps(DesktopEntries.applications.values, root.query, root.rankCounts) : []
    readonly property var windows: root.mounted && root.mode === "switcher"
        ? OverlayLogic.filterWindows(Hyprland.toplevels.values, root.query) : []
    readonly property var clipHits: root.mounted && root.mode === "clipboard"
        ? OverlayLogic.filterClipboard(root.clipPreviews, root.query) : []

    onListPanelChanged: {
        if (listPanel) {
            unloadTimer.stop();
            rankCounts = launchCounts;
            lastPointer = Qt.point(-1, -1);
            query = "";
            mounted = true;
        } else if (mounted) {
            unloadTimer.restart();
        }
    }

    // -- Helper functions ---------------------------------------------------
    function recordLaunch(app) {
        var updatedCounts = Object.assign({}, root.launchCounts);
        updatedCounts[app.id] = (updatedCounts[app.id] || 0) + 1;
        root.launchCounts = updatedCounts;
        launchFile.setText(JSON.stringify(updatedCounts));
    }

    function itemCount() {
        return OverlayLogic.itemCount(mode, apps.length, clipHits.length, windows.length, calculator.result);
    }

    // { title, subtitle, icon (theme icon name or ""), glyph (codepoint) }
    function item(index) {
        return OverlayLogic.buildItem(mode, index, {
            apps: apps,
            clipPreviews: clipPreviews,
            clipHits: clipHits,
            windows: windows,
            calcResult: calculator.result,
            icons: Icons,
            tr: text => qsTr(text),
            lookupDesktopEntry: appId => DesktopEntries.heuristicLookup(appId)
        });
    }

    function activate(index) {
        if (index < 0 || index >= itemCount())
            return;
        if (mode === "launcher") {
            if (calculator.result !== "" && index === 0) {
                Quickshell.clipboardText = calculator.result;
                ShellState.close();
                return;
            }
            var app = apps[index - (calculator.result !== "" ? 1 : 0)];
            var launchSpec = OverlayLogic.buildLaunchSpec(app, Quickshell.shellDir, Settings.useSystemdScope);
            if (launchSpec === null)
                app.execute();
            else
                Quickshell.execDetached(launchSpec);
            root.recordLaunch(app);
        } else if (mode === "clipboard") {
            if (ClipboardHistory.clearing)
                return;
            ClipboardHistory.paste(clipIds[clipHits[index]]);
        } else if (windows[index].wayland) {
            windows[index].wayland.activate();
        }
        ShellState.close();
    }


    // -- Visual tree --------------------------------------------------------
    LazyLoader {
        active: root.mounted

        ModalLayer {
            id: window

            active: root.listPanel
            keepVisible: card.animating
            scrimVisible: true

            function resetInput() {
                search.text = "";
                list.currentIndex = 0;
                search.focusInput();
            }

            onActiveChanged: if (active) resetInput()
            Component.onCompleted: if (active) resetInput()

            // Centered window for every list panel.
            PanelCard {
                id: card
                shown: window.active
                width: Math.min(window.width - Theme.barInsetLeft - Theme.barInsetRight - 80, 620)
                height: Math.min(window.height - Theme.barInsetTop - Theme.barInsetBottom - 80, 540)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingM
                    spacing: Theme.spacingS

                    // Header (title-bar band)
                    PanelHeader {
                        Layout.preferredHeight: Theme.px(28)
                        codepoint: root.currentLabels.glyph
                        title: root.currentLabels.title
                        trailingSpacing: Theme.spacingS

                        StyledText {
                            text: (list.count === 1 ? qsTr("%1 item") : qsTr("%1 items")).arg(list.count)
                            color: Theme.textSurfaceVariant
                            font.pixelSize: Theme.fontSmall
                        }
                        ActionButton {
                            id: clearClipboard
                            visible: root.mode === "clipboard" && ClipboardHistory.enabled
                            enabled: !ClipboardHistory.clearing
                            active: activeFocus
                            keyboardActivate: false
                            text: qsTr("Clear clipboard")
                            Accessible.name: text
                            onClicked: ClipboardHistory.clear()
                            Keys.onReturnPressed: clearFromKeyboard()
                            Keys.onEnterPressed: clearFromKeyboard()
                            Keys.onSpacePressed: clearFromKeyboard()
                            Keys.onEscapePressed: ShellState.close()
                            Keys.onTabPressed: search.focusInput()
                            Keys.onBacktabPressed: search.focusInput()

                            function clearFromKeyboard() {
                                search.focusInput();
                                ClipboardHistory.clear();
                            }
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        visible: root.mode === "clipboard" && ClipboardHistory.enabled && ClipboardHistory.clearFailed
                        text: qsTr("Could not fully clear the clipboard. Try again.")
                        wrapMode: Text.WordWrap
                    }

                    // Recessed list well (Start menu's left pane)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.radius
                        color: Theme.inset
                        border.width: 1
                        border.color: Theme.insetBorder

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 1
                            radius: Theme.radius
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.outlineFaint
                        }

                        ListView {
                            id: list
                            anchors.fill: parent
                            anchors.margins: Theme.spacingXs
                            clip: true
                            spacing: 1
                            model: root.itemCount()
                            currentIndex: 0
                            boundsBehavior: Flickable.StopAtBounds
                            highlightMoveDuration: Theme.durShort
                            highlightResizeDuration: 0
                            highlight: Highlight {
                                radius: Theme.radius
                                bordered: true
                                level: 0.9
                            }

                            StyledText {
                                anchors.centerIn: parent
                                visible: list.count === 0
                                color: Theme.textSurfaceVariant
                                text: root.mode === "clipboard" && root.clipIds.length === 0
                                    ? qsTr("No clipboard history.") : qsTr("No items match your search.")
                            }

                            delegate: Item {
                                id: row
                                required property int index
                                readonly property var entry: root.item(index)
                                readonly property bool current: ListView.isCurrentItem

                                width: ListView.view.width
                                implicitHeight: entry.subtitle === "" ? 38 : 46

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.spacingS
                                    anchors.rightMargin: Theme.spacingS
                                    spacing: Theme.spacingS

                                    Item {
                                        implicitWidth: Theme.px(32)
                                        implicitHeight: Theme.px(32)

                                        IconImage {
                                            id: icon
                                            anchors.fill: parent
                                            visible: row.entry.icon !== "" && status === Image.Ready
                                            source: row.entry.icon !== "" ? Quickshell.iconPath(row.entry.icon, true) : ""
                                            asynchronous: true
                                        }

                                        MdIcon {
                                            anchors.centerIn: parent
                                            visible: !icon.visible
                                            codepoint: row.entry.glyph
                                            font.pixelSize: Theme.iconPx(20)
                                            color: row.current ? Theme.accent : Theme.textSurfaceVariant
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        StyledText {
                                            Layout.fillWidth: true
                                            text: row.entry.title
                                            font.weight: row.current ? Font.DemiBold : Font.Normal
                                        }

                                        StyledText {
                                            Layout.fillWidth: true
                                            visible: row.entry.subtitle !== ""
                                            text: row.entry.subtitle
                                            font.pixelSize: Theme.fontSmall
                                            color: Theme.textSurfaceVariant
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onPositionChanged: mouse => {
                                        var scenePoint = mapToItem(null, mouse.x, mouse.y);
                                        var pointerMoved = root.lastPointer.x >= 0 && (scenePoint.x !== root.lastPointer.x || scenePoint.y !== root.lastPointer.y);
                                        root.lastPointer = scenePoint;
                                        if (pointerMoved)
                                            list.currentIndex = row.index;
                                    }
                                    onClicked: root.activate(row.index)
                                }
                            }
                        }
                    }

                    // Search box at the bottom
                    TextField {
                        id: search
                        Layout.fillWidth: true
                        implicitHeight: Theme.px(32)
                        selectionColor: Theme.primaryContainer
                        selectedTextColor: Theme.textPrimaryContainer
                        placeholder: root.currentLabels.placeholder
                        onTextChanged: {
                            root.query = text;
                            list.currentIndex = 0;
                        }
                        onAccepted: root.activate(list.currentIndex)
                        Keys.onEscapePressed: ShellState.close()
                        Keys.onUpPressed: list.decrementCurrentIndex()
                        Keys.onDownPressed: list.incrementCurrentIndex()
                        Keys.onTabPressed: {
                            if (clearClipboard.visible && clearClipboard.enabled)
                                clearClipboard.forceActiveFocus();
                            else
                                list.incrementCurrentIndex();
                        }
                        Keys.onBacktabPressed: {
                            if (clearClipboard.visible && clearClipboard.enabled)
                                clearClipboard.forceActiveFocus();
                            else
                                list.decrementCurrentIndex();
                        }
                        trailing: MdIcon {
                            codepoint: Icons.magnify
                            color: Theme.textSurfaceVariant
                        }
                    }
                }
            }
        }
    }

    // -- Lifecycle and background objects -----------------------------------
    Timer {
        id: unloadTimer
        interval: Theme.durLong + 150
        onTriggered: if (!root.listPanel) root.mounted = false
    }

    LauncherCalculator {
        id: calculator
        query: root.query
        active: ShellState.panel === "launcher"
    }

    Connections {
        target: ShellState
        function onPanelChanged() {
            if (root.listPanel)
                root.mode = ShellState.panel;
        }
    }

    Connections {
        target: ClipboardHistory
        function onMaxItemsChanged() {
            if (root.listPanel && root.mode === "clipboard")
                ClipboardHistory.refresh();
        }
    }

    FileView {
        id: launchFile
        path: root.stateDir + "/launches.json"
        printErrors: false
        onLoaded: {
            try {
                var parsed = JSON.parse(text());
                root.launchCounts = parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : {};
            } catch (parseError) {
                root.launchCounts = {};
            }
        }
        onLoadFailed: {
            root.launchCounts = {};
            Quickshell.execDetached(["mkdir", "-p", root.stateDir]);
        }
    }

    IpcHandler {
        target: "panel"

        function toggle(name: string): void {
            ShellState.toggle(name);
            if (name === "clipboard" && ShellState.panel === "clipboard")
                ClipboardHistory.refresh();

        }

        function close(): void {
            ShellState.close();
        }
    }

}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell
import qs

// Global settings dialog (ShellState.panel "settings"; quick settings cog,
// or `qs ipc call settings toggle`). Organized into logical sections with
// titled sub-groups, an inline theme gallery, and cross-section live search.
// Built only from generic primitives so every theme styles it natively.
Scope {
    id: root

    // -- Public / derived state ---------------------------------------------
    readonly property bool open: ShellState.panel === "settings"
    readonly property alias window: window
    readonly property string section: {
        var raw = ShellState.settingsSection;
        if (raw === "theme")
            return "appearance";
        if (raw === "layout")
            return "bar";
        if (raw === "text" || raw === "motion")
            return "display";
        if (raw === "privacy")
            return "desktop";
        return raw;
    }
    property string searchQuery: ""
    readonly property string normalizedQuery: searchQuery.trim().toLowerCase()
    readonly property bool searchActive: normalizedQuery !== ""

    onSectionChanged: flick.contentY = 0
    onSearchQueryChanged: flick.contentY = 0
    onOpenChanged: {
        if (open) {
            Theme.scan();
        } else {
            searchQuery = "";
            searchField.text = "";
        }
    }
    Component.onCompleted: if (open) Theme.scan()

    // Static section definitions: dynamic defaults (`defToken`), vertical labels
    // (`verticalLabel`), and conditional visibility (`visibleWhen`) are resolved
    // reactively inside SettingsRow/SettingsGroup so rows never tear down mid-edit.
    readonly property var sections: [
        {
            id: "appearance",
            title: qsTr("Appearance"),
            subtitle: qsTr("Theme, color palette, and surface styling"),
            glyph: Icons.palette,
            groups: [
                {
                    title: qsTr("Color palette"),
                    rows: [
                        {
                            key: "accent",
                            label: qsTr("Accent source"),
                            description: qsTr("Use the theme palette, sample colors from your wallpaper, or pick a custom hue"),
                            kind: "accent",
                            def: ""
                        }
                    ]
                },
                {
                    title: qsTr("Surfaces & shape"),
                    rows: [
                        {
                            key: "radius",
                            label: qsTr("Corner roundness"),
                            description: qsTr("Scale rounded corners across panels and controls (0% is square)"),
                            defaultLabel: qsTr("Theme default"),
                            kind: "slider", min: 0, max: 2, step: 0.1, unit: "pct", def: 1
                        },
                        {
                            key: "panelOpacity",
                            label: qsTr("Panel opacity"),
                            description: qsTr("Background opacity of flyouts, dialogs, and notification toasts"),
                            kind: "slider", min: 0, max: 1, step: 0.01, unit: "pct", defToken: "panelOpacity"
                        },
                        {
                            key: "dim",
                            label: qsTr("Dimmed-item opacity"),
                            description: qsTr("Opacity of inactive indicators and disabled controls"),
                            kind: "slider", min: 0.15, max: 0.9, step: 0.05, unit: "pct", def: 0.5
                        }
                    ]
                }
            ]
        },
        {
            id: "bar",
            title: qsTr("Bar"),
            subtitle: qsTr("Screen edge, layout style, workspaces, and transparency"),
            glyph: Icons.viewDashboard,
            groups: [
                {
                    title: qsTr("Placement & style"),
                    rows: [
                        {
                            key: "barPosition",
                            label: qsTr("Position"),
                            description: qsTr("Choose which screen edge holds the bar"),
                            kind: "choice",
                            choices: [
                                { value: "top", label: qsTr("Top") },
                                { value: "bottom", label: qsTr("Bottom") },
                                { value: "left", label: qsTr("Left") },
                                { value: "right", label: qsTr("Right") }
                            ],
                            def: "top"
                        },
                        {
                            key: "barStyle",
                            label: qsTr("Style"),
                            description: qsTr("Single continuous strip or separate pill islands"),
                            kind: "choice",
                            choices: [
                                { value: "full", label: qsTr("Full width"), verticalLabel: qsTr("Full height") },
                                { value: "pills", label: qsTr("Pills") }
                            ],
                            def: "full"
                        },
                        {
                            key: "barFloating",
                            label: qsTr("Floating"),
                            description: qsTr("Detach the bar away from the screen edges"),
                            kind: "switch",
                            def: false
                        },
                        {
                            key: "barGap",
                            label: qsTr("Edge gap"),
                            description: qsTr("Space between a floating bar and the screen edges"),
                            kind: "slider", min: 0, max: 24, step: 1, unit: "px", def: 8, onRelease: true,
                            visibleWhen: "barFloating"
                        }
                    ]
                },
                {
                    title: qsTr("Size & transparency"),
                    rows: [
                        {
                            key: "barHeight",
                            label: qsTr("Bar height"),
                            verticalLabel: qsTr("Bar width"),
                            description: qsTr("Thickness of the bar strip"),
                            kind: "slider", min: 28, max: 64, step: 1, unit: "px", def: 34, onRelease: true
                        },
                        {
                            key: "barOpacity",
                            label: qsTr("Bar opacity"),
                            description: qsTr("Background opacity of the bar surface"),
                            kind: "slider", min: 0, max: 1, step: 0.01, unit: "pct", defToken: "barOpacity"
                        }
                    ]
                },
                {
                    title: qsTr("Workspaces"),
                    rows: [
                        {
                            key: "workspaceStyle",
                            label: qsTr("Indicator style"),
                            description: qsTr("How workspaces are shown on the bar"),
                            kind: "choice",
                            choices: [
                                { value: "dots", label: qsTr("Dots") },
                                { value: "numbers", label: qsTr("Numbers") },
                                { value: "pills", label: qsTr("Pills") },
                                { value: "diamonds", label: qsTr("Diamonds") }
                            ],
                            def: "dots"
                        }
                    ]
                }
            ]
        },
        {
            id: "display",
            title: qsTr("Display & typography"),
            subtitle: qsTr("Scaling, spacing, fonts, and animation behavior"),
            glyph: Icons.formatFont,
            groups: [
                {
                    title: qsTr("Sizing & layout"),
                    rows: [
                        {
                            key: "scale",
                            label: qsTr("Interface scale"),
                            description: qsTr("Scales the entire shell proportionally"),
                            kind: "slider", min: 0.75, max: 1.5, step: 0.05, unit: "pct", def: 1, onRelease: true
                        },
                        {
                            key: "spacing",
                            label: qsTr("Interface spacing"),
                            description: qsTr("Padding and gaps between controls"),
                            defaultLabel: qsTr("Default"),
                            kind: "slider", min: 0.5, max: 2, step: 0.05, unit: "pct", def: 1
                        },
                        {
                            key: "panelWidth",
                            label: qsTr("Panel width"),
                            description: qsTr("Width multiplier for popout panels and dialogs"),
                            defaultLabel: qsTr("Default"),
                            kind: "slider", min: 0.8, max: 1.5, step: 0.05, unit: "pct", def: 1, onRelease: true
                        },
                        {
                            key: "iconSize",
                            label: qsTr("Icon size"),
                            description: qsTr("Base size of interface icons"),
                            kind: "slider", min: 12, max: 24, step: 1, unit: "px", def: 16
                        }
                    ]
                },
                {
                    title: qsTr("Typography"),
                    rows: [
                        {
                            key: "font",
                            label: qsTr("Font family"),
                            description: qsTr("Shared interface font across all themes"),
                            kind: "font",
                            def: ""
                        },
                        {
                            key: "fontSize",
                            label: qsTr("Text size"),
                            description: qsTr("Base body text size"),
                            kind: "slider", min: 9, max: 20, step: 1, unit: "px", def: 13
                        }
                    ]
                },
                {
                    title: qsTr("Motion"),
                    rows: [
                        {
                            key: "reduceMotion",
                            label: qsTr("Reduce motion"),
                            description: qsTr("Disable panel and control animations"),
                            kind: "switch",
                            def: false
                        },
                        {
                            key: "animationSpeed",
                            label: qsTr("Animation speed"),
                            description: qsTr("Higher values make transitions faster"),
                            kind: "slider", min: 0.25, max: 3, step: 0.05, unit: "x", def: 1,
                            visibleWhen: "!reduceMotion"
                        }
                    ]
                }
            ]
        },
        {
            id: "sysmon",
            title: qsTr("System monitor"),
            subtitle: qsTr("Choose what appears in the expanded System Monitor panel"),
            glyph: Icons.speedometer,
            groups: [
                {
                    title: qsTr("Resources"),
                    rows: [
                        { key: "sysmonShowCpu", label: qsTr("CPU"), description: qsTr("Processor utilization bar"), kind: "switch", def: true },
                        { key: "sysmonShowMemory", label: qsTr("Memory"), description: qsTr("System RAM usage and capacity"), kind: "switch", def: true },
                        { key: "sysmonShowGpu", label: qsTr("GPU"), description: qsTr("Graphics activity and clock speed"), kind: "switch", def: true },
                        { key: "sysmonShowGpuMemory", label: qsTr("Video memory"), description: qsTr("Dedicated GPU memory usage"), kind: "switch", def: true, visibleWhen: "sysmonShowGpu" },
                        { key: "sysmonShowDisks", label: qsTr("Disks"), description: qsTr("Mounted filesystem usage"), kind: "switch", def: true }
                    ]
                },
                {
                    title: qsTr("Details"),
                    rows: [
                        { key: "sysmonShowTemperatures", label: qsTr("Temperatures"), description: qsTr("Show CPU and GPU temperature readings"), kind: "switch", def: true, visibleWhen: "sysmonShowCpuOrGpu" }
                    ]
                }
            ]
        },
        {
            id: "desktop",
            title: qsTr("Desktop & privacy"),
            subtitle: qsTr("Clipboard history and lock screen"),
            glyph: Icons.lock,
            groups: [
                {
                    title: qsTr("Clipboard"),
                    rows: [
                        {
                            key: "clipboardHistory",
                            label: qsTr("Clipboard history"),
                            description: qsTr("Save copied items for the clipboard history overlay"),
                            kind: "switch",
                            def: true
                        },
                        {
                            key: "clipboardHistoryLimit",
                            label: qsTr("Max history size"),
                            description: qsTr("Maximum entries kept in clipboard history"),
                            kind: "slider", min: 1, max: 999, step: 1, unit: "items", def: 80, onRelease: true,
                            visibleWhen: "clipboardHistory"
                        }
                    ]
                },
                {
                    title: qsTr("Lock screen"),
                    rows: [
                        {
                            key: "avatarSize",
                            label: qsTr("Avatar size"),
                            description: qsTr("Profile image diameter on the lock screen"),
                            kind: "slider", min: 64, max: 192, step: 4, unit: "px", def: 112
                        }
                    ]
                }
            ]
        },
        {
            id: "about",
            title: qsTr("About"),
            subtitle: qsTr("Version, active theme, and license"),
            glyph: Icons.information,
            groups: []
        }
    ]

    readonly property var primarySections: sections.filter(s => s.id !== "about")
    readonly property var aboutSection: sections.find(s => s.id === "about")

    readonly property var currentSection: {
        for (var i = 0; i < sections.length; i++) {
            if (sections[i].id === section)
                return sections[i];
        }
        return sections[0];
    }

    readonly property bool sectionModified: isSectionModified(currentSection)

    readonly property bool themeMatchesSearch: {
        if (!searchActive)
            return false;
        if ("theme themes look style appearance".indexOf(normalizedQuery) >= 0)
            return true;
        for (var i = 0; i < Theme.themes.length; i++) {
            var entry = Theme.themes[i];
            if ((entry.name || "").toLowerCase().indexOf(normalizedQuery) >= 0
                || (entry.id || "").toLowerCase().indexOf(normalizedQuery) >= 0
                || (entry.description || "").toLowerCase().indexOf(normalizedQuery) >= 0)
                return true;
        }
        return false;
    }

    readonly property var searchGroups: {
        if (!searchActive)
            return [];
        var matches = [];
        for (var i = 0; i < sections.length; i++) {
            var sec = sections[i];
            var secMatches = sec.title.toLowerCase().indexOf(normalizedQuery) >= 0;
            for (var j = 0; j < sec.groups.length; j++) {
                var grp = sec.groups[j];
                var grpMatches = secMatches || grp.title.toLowerCase().indexOf(normalizedQuery) >= 0;
                var matchedRows = grp.rows.filter(rowSpec => grpMatches || rowMatchesQuery(rowSpec, normalizedQuery));
                if (matchedRows.length > 0) {
                    matches.push({
                        title: sec.title + "  \u00b7  " + grp.title,
                        rows: matchedRows
                    });
                }
            }
        }
        return matches;
    }

    readonly property bool showThemeGallery: searchActive ? themeMatchesSearch : currentSection.id === "appearance"
    readonly property var displayedGroups: searchActive ? searchGroups : currentSection.groups
    readonly property bool noSearchResults: searchActive && !showThemeGallery && searchGroups.length === 0

    // -- Helper functions ---------------------------------------------------
    function sectionRows(sectionSpec) {
        if (!sectionSpec || !sectionSpec.groups)
            return [];
        var collected = [];
        for (var i = 0; i < sectionSpec.groups.length; i++)
            collected = collected.concat(sectionSpec.groups[i].rows);
        return collected;
    }

    function sectionKeys(sectionSpec) {
        return sectionRows(sectionSpec).map(rowSpec => rowSpec.key);
    }

    function resolveDefault(rowSpec) {
        if (rowSpec.defToken === "panelOpacity")
            return Theme.themePanel.a;
        if (rowSpec.defToken === "barOpacity")
            return Theme.themeBar.a;
        return rowSpec.def;
    }

    function isRowAvailable(rowSpec) {
        if (!rowSpec)
            return false;
        var condition = rowSpec.visibleWhen || "";
        if (condition === "barFloating")
            return Theme.barFloating;
        if (condition === "!reduceMotion")
            return !Theme.reduceMotion;
        if (condition === "clipboardHistory")
            return Settings.clipboardHistory;
        if (condition === "sysmonShowGpu")
            return Settings.sysmonShowGpu;
        if (condition === "sysmonShowCpuOrGpu")
            return Settings.sysmonShowCpu || Settings.sysmonShowGpu;
        return true;
    }

    function isSectionModified(sectionSpec) {
        var allRows = sectionRows(sectionSpec);
        for (var i = 0; i < allRows.length; i++) {
            if (Settings.isModified(allRows[i].key, resolveDefault(allRows[i])))
                return true;
        }
        return false;
    }

    function rowMatchesQuery(rowSpec, needle) {
        if ((rowSpec.label || "").toLowerCase().indexOf(needle) >= 0)
            return true;
        if ((rowSpec.verticalLabel || "").toLowerCase().indexOf(needle) >= 0)
            return true;
        if ((rowSpec.description || "").toLowerCase().indexOf(needle) >= 0)
            return true;
        if ((rowSpec.key || "").toLowerCase().indexOf(needle) >= 0)
            return true;
        if (Array.isArray(rowSpec.choices)) {
            for (var i = 0; i < rowSpec.choices.length; i++) {
                var choice = rowSpec.choices[i];
                if ((choice.label || "").toLowerCase().indexOf(needle) >= 0
                    || (choice.verticalLabel || "").toLowerCase().indexOf(needle) >= 0)
                    return true;
            }
        }
        return false;
    }

    function cancelGroupEdits() {
        for (var i = 0; i < groupRepeater.count; i++) {
            var item = groupRepeater.itemAt(i);
            if (item)
                item.cancelEdits();
        }
    }

    function clearSearch() {
        searchQuery = "";
        searchField.text = "";
    }

    // -- Inline components --------------------------------------------------
    component SidebarItem: Button {
        id: navButton
        required property var sectionSpec
        readonly property bool isCurrent: !root.searchActive && root.currentSection.id === sectionSpec.id
        readonly property bool hasChanges: root.isSectionModified(sectionSpec)

        Layout.fillWidth: true
        implicitHeight: Math.max(Theme.px(36), navLabel.implicitHeight + Theme.spacingS * 2)
        active: isCurrent
        activeFocusOnTab: true
        framed: activeFocus
        Accessible.name: sectionSpec.title
        onClicked: {
            root.clearSearch();
            ShellState.settingsSection = sectionSpec.id;
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.spacingM
            anchors.rightMargin: Theme.spacingM
            spacing: Theme.spacingM

            MdIcon {
                codepoint: navButton.sectionSpec.glyph
                color: navButton.isCurrent ? Theme.accent : Theme.textSurface
            }
            StyledText {
                id: navLabel
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: navButton.sectionSpec.title
                font.weight: navButton.isCurrent ? Font.DemiBold : Font.Normal
            }
            Rectangle {
                visible: navButton.hasChanges
                implicitWidth: Theme.px(6)
                implicitHeight: Theme.px(6)
                radius: Theme.radiusFull
                color: Theme.accent
            }
        }
    }

    // -- Visual tree --------------------------------------------------------
    ModalLayer {
        id: window

        active: root.open
        keepVisible: card.animating
        scrimVisible: true

        PanelCard {
            id: card
            shown: root.open
            width: Math.min(window.width - Theme.barInsetLeft - Theme.barInsetRight - Theme.px(64), Theme.widthPx(840))
            height: Math.min(window.height - Theme.barInsetTop - Theme.barInsetBottom - Theme.px(96), Theme.px(620))
            focus: true
            onShownChanged: if (shown) card.forceActiveFocus()
            Component.onCompleted: if (shown) card.forceActiveFocus()
            Keys.onEscapePressed: {
                if (root.searchActive)
                    root.clearSearch();
                else
                    ShellState.close();
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spacingXl
                spacing: Theme.spacingL

                // Header: Settings title + quick search + close
                PanelHeader {
                    prominent: true
                    codepoint: Icons.tune
                    title: qsTr("Settings")
                    subtitle: Settings.invalid ? qsTr("settings.json is not valid JSON: using defaults, changes are not saved") : ""
                    subtitleColor: Theme.textPanelError
                    trailingSpacing: Theme.spacingS

                    TextField {
                        id: searchField
                        objectName: "settingsSearch"
                        Layout.preferredWidth: Theme.px(210)
                        implicitHeight: Theme.px(32)
                        placeholder: qsTr("Search settings\u2026")
                        accessibleName: qsTr("Search settings")
                        inputActiveFocusOnTab: true
                        onTextChanged: root.searchQuery = text
                        Keys.onEscapePressed: {
                            if (text !== "")
                                root.clearSearch();
                            else
                                ShellState.close();
                        }
                        trailing: Item {
                            implicitWidth: Theme.px(22)
                            implicitHeight: Theme.px(22)

                            MdIcon {
                                anchors.centerIn: parent
                                visible: !root.searchActive
                                codepoint: Icons.magnify
                                color: Theme.textSurfaceVariant
                            }
                            IconButton {
                                anchors.fill: parent
                                visible: root.searchActive
                                radius: Theme.radiusFull
                                codepoint: Icons.close
                                icon.font.pixelSize: Theme.iconPx(14)
                                icon.color: Theme.textSurfaceVariant
                                Accessible.name: qsTr("Clear search")
                                onClicked: root.clearSearch()
                            }
                        }
                    }

                    IconButton {
                        implicitWidth: Theme.px(30)
                        radius: Theme.radiusFull
                        codepoint: Icons.close
                        Accessible.name: qsTr("Close settings")
                        onClicked: ShellState.close()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Theme.spacingL

                    // Sidebar navigation with About anchored at the bottom
                    ColumnLayout {
                        Layout.fillHeight: true
                        Layout.fillWidth: false
                        Layout.preferredWidth: Theme.px(196)
                        Layout.maximumWidth: Theme.px(196)
                        spacing: Theme.spacingXs

                        Repeater {
                            model: root.primarySections
                            SidebarItem {
                                required property var modelData
                                sectionSpec: modelData
                            }
                        }

                        Item {
                            Layout.fillHeight: true
                        }

                        Divider {
                            Layout.fillWidth: true
                            Layout.topMargin: Theme.spacingXs
                            Layout.bottomMargin: Theme.spacingXs
                        }

                        SidebarItem {
                            sectionSpec: root.aboutSection
                        }
                    }

                    Divider {
                        Layout.fillHeight: true
                    }

                    // Active section or search results
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Theme.spacingM

                        // Page title + subtitle + section reset action
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.spacingS

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: Theme.px(2)

                                StyledText {
                                    Layout.fillWidth: true
                                    text: root.searchActive ? qsTr("Search results") : root.currentSection.title
                                    wrapMode: Text.WordWrap
                                    font.pixelSize: Theme.fontTitle
                                    font.weight: Font.DemiBold
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    visible: text !== ""
                                    text: root.searchActive
                                        ? qsTr("Showing settings matching \"%1\"").arg(root.searchQuery.trim())
                                        : (root.currentSection.subtitle || "")
                                    wrapMode: Text.WordWrap
                                    font.pixelSize: Theme.fontSmall
                                    color: Theme.textSurfaceVariant
                                }
                            }

                            ActionButton {
                                visible: !root.searchActive && root.sectionModified
                                enabled: visible
                                text: qsTr("Restore defaults")
                                framed: false
                                activeFocusOnTab: true
                                active: activeFocus
                                Accessible.name: qsTr("Restore defaults in %1").arg(root.currentSection.title)
                                onClicked: {
                                    if (enabled) {
                                        root.cancelGroupEdits();
                                        Settings.resetKeys(root.sectionKeys(root.currentSection));
                                    }
                                }
                            }
                        }

                        Flickable {
                            id: flick
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            pixelAligned: true
                            boundsBehavior: Flickable.StopAtBounds
                            flickableDirection: Flickable.VerticalFlick
                            contentWidth: width
                            contentHeight: pageContent.implicitHeight
                            Controls.ScrollBar.vertical: Controls.ScrollBar {
                                policy: Controls.ScrollBar.AsNeeded
                            }

                            ColumnLayout {
                                id: pageContent
                                width: flick.width - Theme.spacingS
                                spacing: Theme.spacingL

                                AboutPage {
                                    shown: root.open && !root.searchActive && root.currentSection.id === "about"
                                }

                                // Inline visual theme gallery (shown in Appearance and matching search)
                                ColumnLayout {
                                    objectName: "themeGallery"
                                    visible: root.showThemeGallery
                                    Layout.fillWidth: true
                                    spacing: Theme.spacingXs

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.leftMargin: Theme.spacingXs
                                        Layout.rightMargin: Theme.spacingXs
                                        spacing: Theme.spacingS

                                        StyledText {
                                            text: qsTr("Theme")
                                            font.pixelSize: Theme.fontSmall
                                            font.weight: Font.DemiBold
                                            color: Theme.textSurfaceVariant
                                        }
                                        StyledText {
                                            Layout.fillWidth: true
                                            text: Theme.name
                                            font.pixelSize: Theme.fontSmall
                                            color: Theme.accent
                                        }
                                        ActionButton {
                                            text: qsTr("Reload")
                                            framed: false
                                            implicitHeight: Theme.px(26)
                                            onClicked: Theme.reload()
                                        }
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: pageContent.width >= Theme.px(440) ? 2 : 1
                                        rowSpacing: Theme.spacingS
                                        columnSpacing: Theme.spacingS

                                        // Model is a count so switching/scanning never destroys cards mid-scroll.
                                        Repeater {
                                            model: root.showThemeGallery ? Theme.themes.length : 0

                                            Button {
                                                id: themeCard
                                                required property int index
                                                readonly property var themeEntry: Theme.themes[index] || ({})
                                                readonly property bool isCurrent: themeEntry.id === Theme.currentId

                                                Layout.fillWidth: true
                                                implicitHeight: Math.max(Theme.px(64), cardRow.implicitHeight + Theme.spacingS * 2)
                                                framed: true
                                                active: isCurrent
                                                passWheel: true
                                                activeFocusOnTab: true
                                                Accessible.name: themeEntry.name || ""
                                                onClicked: Theme.setTheme(themeEntry.id)

                                                // Keep the preview outside ActiveContent so themes show their true colors.
                                                plainContent: ThemePreview {
                                                    id: preview
                                                    anchors.left: parent.left
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    anchors.leftMargin: Theme.spacingS
                                                    spec: themeCard.themeEntry.spec || ({})
                                                }

                                                RowLayout {
                                                    id: cardRow
                                                    anchors.left: parent.left
                                                    anchors.right: parent.right
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    anchors.leftMargin: Theme.spacingS
                                                    anchors.rightMargin: Theme.spacingM
                                                    spacing: Theme.spacingM

                                                    Item {
                                                        implicitWidth: preview.width
                                                        implicitHeight: preview.height
                                                    }

                                                    ColumnLayout {
                                                        Layout.fillWidth: true
                                                        spacing: Theme.px(2)

                                                        StyledText {
                                                            Layout.fillWidth: true
                                                            text: themeCard.themeEntry.name || ""
                                                            font.weight: Font.DemiBold
                                                        }

                                                        StyledText {
                                                            visible: text !== ""
                                                            Layout.fillWidth: true
                                                            text: themeCard.themeEntry.description || ""
                                                            color: Theme.textSurfaceVariant
                                                            font.pixelSize: Theme.fontSmall
                                                            wrapMode: Text.WordWrap
                                                            maximumLineCount: 2
                                                        }
                                                    }

                                                    MdIcon {
                                                        opacity: themeCard.isCurrent ? 1 : 0
                                                        codepoint: Icons.check
                                                        color: Theme.accent
                                                        font.pixelSize: Theme.iconPx(18)
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        Layout.leftMargin: Theme.spacingXs
                                        elide: Text.ElideMiddle
                                        color: Theme.textSurfaceVariant
                                        font.pixelSize: Theme.fontSmall
                                        text: qsTr("Custom themes: ~/.config/zarishell/themes/<name>/theme.json")
                                    }
                                }

                                // Setting groups for the active section (or matching search groups)
                                Repeater {
                                    id: groupRepeater
                                    model: root.displayedGroups

                                    SettingsGroup {
                                        required property var modelData
                                        title: modelData.title
                                        rows: modelData.rows
                                    }
                                }

                                QsEmpty {
                                    objectName: "settingsSearchEmpty"
                                    visible: root.noSearchResults
                                    codepoint: Icons.magnify
                                    title: qsTr("No matching settings")
                                    detail: qsTr("Try searching for another term like bar, font, opacity, or GPU.")
                                    actionText: qsTr("Clear search")
                                    onAction: root.clearSearch()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

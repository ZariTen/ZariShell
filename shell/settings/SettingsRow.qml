pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs

// One setting row inside a SettingsGroup: clear label + optional description,
// full-width controls, click-to-edit numeric values, and a reset button that
// appears only when the value differs from default.
Item {
    id: row

    // -- Public / derived properties ----------------------------------------
    required property var modelData
    readonly property var defaultValue: modelData.defToken === "panelOpacity" ? Theme.themePanel.a
        : modelData.defToken === "barOpacity" ? Theme.themeBar.a
        : modelData.def
    readonly property bool available: {
        var condition = modelData.visibleWhen || "";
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
    readonly property string displayLabel: Theme.barVertical && modelData.verticalLabel ? modelData.verticalLabel : modelData.label
    readonly property string displayDescription: Theme.barVertical && modelData.verticalDescription ? modelData.verticalDescription : (modelData.description || "")
    readonly property bool isModified: Settings.isModified(modelData.key, defaultValue)
    readonly property var currentValue: Settings.get(modelData.key, defaultValue)
    readonly property real displayedSliderValue: {
        if (modelData.kind !== "slider")
            return 0;
        if (slider.pendingValue >= 0)
            return slider.pendingValue;
        var numeric = Number(currentValue);
        return Number.isFinite(numeric) ? Theme.clamp(numeric, modelData.min, modelData.max) : defaultValue;
    }

    // Font picker state (kind "font")
    property bool fontListOpen: false
    readonly property string savedFont: modelData.kind === "font" ? Settings.get(modelData.key, "") : ""
    readonly property bool savedFontMissing: savedFont !== "" && !Qt.fontFamilies().some(family => family.toLowerCase() === savedFont.toLowerCase())

    // Accent picker state (kind "accent")
    readonly property string accentMode: currentValue === "" ? "theme" : currentValue === "wallpaper" ? "wallpaper" : "custom"
    property bool colorPickerOpen: false
    property bool pickingScreenColor: false
    onAccentModeChanged: if (accentMode !== "custom") colorPickerOpen = false

    visible: available
    Layout.fillWidth: true
    implicitHeight: available ? body.implicitHeight + Theme.spacingM * 2 : 0

    // -- Inline components --------------------------------------------------
    component ChoiceButton: Button {
        id: choiceBtn
        required property var modelData
        readonly property string labelText: Theme.barVertical && modelData.verticalLabel ? modelData.verticalLabel : modelData.label
        implicitWidth: Math.max(Theme.px(64), choiceBtnLabel.implicitWidth + Theme.spacingM * 2)
        implicitHeight: Math.max(Theme.px(30), choiceBtnLabel.implicitHeight + Theme.spacingXs * 2)
        framed: true
        passWheel: true
        activeFocusOnTab: true
        active: row.currentValue === modelData.value || activeFocus
        Accessible.name: labelText
        onClicked: Settings.set(row.modelData.key, modelData.value)

        StyledText {
            id: choiceBtnLabel
            anchors.centerIn: parent
            text: choiceBtn.labelText
            font.weight: row.currentValue === choiceBtn.modelData.value ? Font.DemiBold : Font.Normal
        }
    }

    // -- Helper functions ---------------------------------------------------
    function cancelEditing() {
        numberEditor.cancelEditing();
    }

    function formatValue(rowSpec, numericValue) {
        if (rowSpec.defaultLabel && !Settings.isModified(rowSpec.key, row.defaultValue) && slider.pendingValue < 0)
            return rowSpec.defaultLabel;
        if (rowSpec.unit === "pct")
            return Math.round(numericValue * 100) + "%";
        if (rowSpec.unit === "px")
            return Math.round(numericValue) + " px";
        if (rowSpec.unit === "items") {
            var count = Math.round(numericValue);
            return (count === 1 ? qsTr("%1 item") : qsTr("%1 items")).arg(count);
        }
        return numericValue.toFixed(2) + "x";
    }

    function snapValue(rowSpec, ratio) {
        var stepped = rowSpec.min + Math.round(ratio * (rowSpec.max - rowSpec.min) / rowSpec.step) * rowSpec.step;
        return Math.round(Theme.clamp(stepped, rowSpec.min, rowSpec.max) * 100) / 100;
    }

    // An empty family means the default font (the key is removed).
    function pickFont(family) {
        if (family === "")
            Settings.reset(modelData.key);
        else
            Settings.set(modelData.key, family);
        fontListOpen = false;
    }

    function closePickers() {
        fontListOpen = false;
        colorPickerOpen = false;
    }

    onVisibleChanged: if (!visible) closePickers()

    Connections {
        target: ShellState
        function onPanelChanged() {
            if (ShellState.panel !== "settings")
                row.closePickers();
        }
    }

    // -- Visual tree --------------------------------------------------------
    ColumnLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Theme.spacingM
        anchors.rightMargin: Theme.spacingM
        anchors.topMargin: Theme.spacingM
        spacing: Theme.spacingS

        // Header: label + optional description on the left; reset + inline control on the right.
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingM

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: Theme.px(2)

                StyledText {
                    Layout.fillWidth: true
                    text: row.displayLabel
                    font.weight: Font.Medium
                    wrapMode: Text.WordWrap
                    elide: Text.ElideNone
                    color: Theme.textSurface
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: row.displayDescription !== ""
                    text: row.displayDescription
                    font.pixelSize: Theme.fontSmall
                    wrapMode: Text.WordWrap
                    elide: Text.ElideNone
                    color: Theme.textSurfaceVariant
                }
            }

            RowLayout {
                Layout.alignment: Qt.AlignVCenter
                spacing: Theme.spacingS

                IconButton {
                    visible: row.isModified
                    implicitWidth: Theme.px(28)
                    implicitHeight: Theme.px(28)
                    radius: Theme.radiusFull
                    passWheel: true
                    codepoint: Icons.restore
                    icon.color: Theme.textSurfaceVariant
                    activeFocusOnTab: true
                    active: activeFocus
                    Accessible.name: qsTr("Restore %1 to default").arg(row.displayLabel)
                    onClicked: {
                        numberEditor.cancelEditing();
                        slider.pendingValue = -1;
                        Settings.reset(row.modelData.key);
                    }
                }

                SettingsNumber {
                    id: numberEditor
                    visible: row.modelData.kind === "slider"
                    spec: row.modelData
                    value: row.modelData.kind === "slider" ? row.displayedSliderValue : 0
                    displayText: row.modelData.kind === "slider" ? row.formatValue(row.modelData, row.displayedSliderValue) : ""
                    onEdited: value => {
                        slider.pendingValue = -1;
                        Settings.set(row.modelData.key, value);
                    }
                }

                Switch {
                    visible: row.modelData.kind === "switch"
                    checked: row.modelData.kind === "switch" && row.currentValue === true
                    Accessible.name: row.displayLabel
                    onToggled: Settings.set(row.modelData.key, !checked)
                }
            }
        }

        // Full-width slider track for precise, comfortable adjustment.
        Slider {
            id: slider
            property real pendingValue: -1

            visible: row.modelData.kind === "slider"
            Layout.fillWidth: true
            tone: "accent"
            step: row.modelData.kind === "slider" && row.modelData.max > row.modelData.min
                ? Math.max(0.02, row.modelData.step / (row.modelData.max - row.modelData.min))
                : 0.05
            value: {
                if (row.modelData.kind !== "slider")
                    return 0;
                return (row.displayedSliderValue - row.modelData.min) / (row.modelData.max - row.modelData.min);
            }
            onMoved: ratio => {
                numberEditor.cancelEditing();
                var snapped = row.snapValue(row.modelData, ratio);
                if (row.modelData.onRelease && pressed) {
                    pendingValue = snapped;
                } else {
                    pendingValue = -1;
                    Settings.set(row.modelData.key, snapped);
                }
            }
            onReleased: ratio => {
                if (row.modelData.onRelease) {
                    Settings.set(row.modelData.key, row.snapValue(row.modelData, ratio));
                    pendingValue = -1;
                }
            }
        }

        // Segmented choices
        Flow {
            visible: row.modelData.kind === "choice"
            Layout.fillWidth: true
            spacing: Theme.spacingXs

            Repeater {
                model: row.modelData.kind === "choice" ? row.modelData.choices : []
                ChoiceButton {}
            }
        }

        // Accent mode selector
        Flow {
            visible: row.modelData.kind === "accent"
            Layout.fillWidth: true
            spacing: Theme.spacingXs

            Repeater {
                model: row.modelData.kind === "accent" ? [
                    { value: "theme", label: qsTr("Theme") },
                    { value: "wallpaper", label: qsTr("Wallpaper") },
                    { value: "custom", label: qsTr("Custom") }
                ] : []

                Button {
                    id: accentButton
                    required property var modelData
                    readonly property string accentSource: modelData.value
                    implicitWidth: Math.max(Theme.px(74), accentLabel.implicitWidth + Theme.spacingM * 2)
                    implicitHeight: Theme.px(30)
                    framed: true
                    passWheel: true
                    activeFocusOnTab: true
                    active: row.accentMode === accentSource || activeFocus
                    Accessible.name: modelData.label
                    onClicked: {
                        if (accentSource === "theme")
                            Settings.reset("accent");
                        else if (accentSource === "wallpaper")
                            Settings.set("accent", "wallpaper");
                        else {
                            if (row.accentMode !== "custom")
                                Settings.set("accent", Theme.accentSeed.toString());
                            row.colorPickerOpen = true;
                        }
                    }

                    StyledText {
                        id: accentLabel
                        anchors.centerIn: parent
                        text: accentButton.modelData.label
                        font.weight: row.accentMode === accentButton.accentSource ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }

        // Custom accent hex input & color picker toggle
        RowLayout {
            id: customControls
            visible: row.modelData.kind === "accent" && row.accentMode === "custom"
            Layout.fillWidth: true
            spacing: Theme.spacingS

            TextField {
                id: hexInput
                Layout.fillWidth: true
                implicitHeight: Theme.px(32)
                maximumLength: 9
                inputActiveFocusOnTab: true
                accessibleName: qsTr("Custom accent hex color")
                text: /^#/.test(row.currentValue) ? row.currentValue : ""
                onAccepted: {
                    var trimmedHex = text.trim();
                    if (/^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(trimmedHex))
                        Settings.set("accent", trimmedHex);
                }
            }

            Button {
                implicitWidth: Theme.px(32)
                implicitHeight: Theme.px(32)
                radius: Theme.radiusFull
                passWheel: true
                activeFocusOnTab: true
                active: activeFocus
                Accessible.name: qsTr("Choose custom accent color")
                onClicked: row.colorPickerOpen = !row.colorPickerOpen

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: Math.min(width, height) / 2
                    color: Theme.accentSeed
                    border.width: 1
                    border.color: Theme.border
                }
            }
        }

        // Lazily loaded HSV color picker + eyedropper (kept alive while picking from screen).
        Loader {
            id: accentPickerLoader
            active: row.modelData.kind === "accent" && (row.colorPickerOpen || row.pickingScreenColor)
            visible: row.colorPickerOpen
            Layout.fillWidth: true
            Layout.preferredHeight: row.colorPickerOpen ? Theme.px(156) : 0
            sourceComponent: Component {
                SettingsAccentPicker {
                    onEyedropperStarted: row.pickingScreenColor = true
                    onEyedropperFinished: row.pickingScreenColor = false
                }
            }
        }

        // Font family dropdown button
        Button {
            visible: row.modelData.kind === "font"
            Layout.fillWidth: true
            implicitHeight: Theme.px(34)
            framed: true
            passWheel: true
            activeFocusOnTab: true
            active: row.fontListOpen || activeFocus
            onClicked: row.fontListOpen = !row.fontListOpen

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingM
                anchors.rightMargin: Theme.spacingM
                spacing: Theme.spacingS

                StyledText {
                    Layout.fillWidth: true
                    text: row.savedFont !== "" ? row.savedFont : qsTr("%1 (default)").arg(Theme.defaultFont)
                    font.family: row.savedFont !== "" && !row.savedFontMissing ? row.savedFont : Theme.defaultFont
                    color: row.savedFont !== "" ? Theme.textSurface : Theme.textSurfaceVariant
                    font.italic: row.savedFont === ""
                }
                StyledText {
                    visible: row.savedFontMissing
                    text: qsTr("not installed")
                    color: Theme.textPanelError
                    font.pixelSize: Theme.fontSmall
                }
                MdIcon {
                    codepoint: row.fontListOpen ? Icons.chevronUp : Icons.chevronDown
                    color: Theme.textSurfaceVariant
                }
            }
        }

        // Lazily loaded searchable font picker
        Loader {
            id: fontPickerLoader
            active: row.modelData.kind === "font" && row.fontListOpen
            visible: active
            Layout.fillWidth: true
            Layout.preferredHeight: active ? Theme.px(250) : 0
            sourceComponent: Component {
                SettingsFontPicker {
                    savedFont: row.savedFont
                    savedFontMissing: row.savedFontMissing
                    onPicked: family => row.pickFont(family)
                    onClosed: row.fontListOpen = false
                }
            }
        }
    }
}

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs

// One row of the settings panel: label, control, value and a reset button.
// `modelData` is a row spec from SettingsPanel.qml.
Item {
    id: row

    // -- Public / derived properties ----------------------------------------
    required property var modelData
    readonly property bool stackedChoice: modelData.kind === "choice" && modelData.choiceLayout === "stacked"
    readonly property bool isModified: Settings.isModified(modelData.key, modelData.def)
    readonly property var currentValue: Settings.get(modelData.key, modelData.def)
    readonly property real displayedSliderValue: {
        if (modelData.kind !== "slider")
            return 0;
        if (slider.pendingValue >= 0)
            return slider.pendingValue;
        var numeric = Number(currentValue);
        return Number.isFinite(numeric) ? Theme.clamp(numeric, modelData.min, modelData.max) : modelData.def;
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

    Layout.fillWidth: true
    implicitHeight: controls.height
        + (customControls.visible ? customControls.height + Theme.spacingS : 0)
        + (stackedChoice ? wrappedChoices.height + Theme.spacingS : 0)
        + (fontListOpen ? fontPickerLoader.height : 0)
        + (colorPickerOpen ? accentPickerLoader.height + Theme.spacingS : 0)

    // -- Inline components --------------------------------------------------
    component ChoiceButton: Button {
        id: choiceBtn
        required property var modelData
        implicitWidth: choiceBtnLabel.implicitWidth + Theme.spacingM * 2
        implicitHeight: Math.max(Theme.px(30), choiceBtnLabel.implicitHeight + Theme.spacingXs * 2)
        framed: true
        active: row.currentValue === modelData.value
        onClicked: Settings.set(row.modelData.key, modelData.value)

        StyledText {
            id: choiceBtnLabel
            anchors.centerIn: parent
            text: choiceBtn.modelData.label
        }
    }

    // -- Helper functions ---------------------------------------------------
    function cancelEditing() {
        numberEditor.cancelEditing();
    }

    function formatValue(rowSpec, numericValue) {
        if (rowSpec.defaultLabel && !Settings.isModified(rowSpec.key, rowSpec.def) && slider.pendingValue < 0)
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

    // An empty family means the theme's font (the key is removed).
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
    RowLayout {
        id: controls
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Math.max(Theme.px(40), implicitHeight)
        anchors.leftMargin: Theme.spacingM
        anchors.rightMargin: Theme.spacingXs
        spacing: Theme.spacingM

        StyledText {
            Layout.preferredWidth: row.stackedChoice ? implicitWidth : Theme.px(140)
            Layout.fillWidth: row.stackedChoice
            text: row.modelData.label
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
            color: row.isModified ? Theme.textSurface : Theme.textSurfaceVariant
        }

        // Slider
        Slider {
            id: slider
            property real pendingValue: -1

            visible: row.modelData.kind === "slider"
            Layout.fillWidth: true
            tone: "accent"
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

        // Switch
        Item {
            visible: row.modelData.kind === "switch"
            Layout.fillWidth: true
        }
        Switch {
            visible: row.modelData.kind === "switch"
            checked: row.modelData.kind === "switch" && row.currentValue === true
            onToggled: Settings.set(row.modelData.key, !checked)
        }

        // Font family: shows the current family; opens the list below
        Button {
            visible: row.modelData.kind === "font"
            Layout.fillWidth: true
            implicitHeight: Theme.px(30)
            framed: true
            active: row.fontListOpen
            onClicked: row.fontListOpen = !row.fontListOpen

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingS
                anchors.rightMargin: Theme.spacingS
                spacing: Theme.spacingS
                StyledText {
                    Layout.fillWidth: true
                    text: row.savedFont !== "" ? row.savedFont : qsTr("%1 (default)").arg(Theme.defaultFont)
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

        Flow {
            visible: row.modelData.kind === "accent"
            Layout.fillWidth: true
            spacing: Theme.spacingXs
            Repeater {
                model: [
                    { value: "theme", label: qsTr("Theme") },
                    { value: "wallpaper", label: qsTr("Wallpaper") },
                    { value: "custom", label: qsTr("Custom") }
                ]
                Button {
                    id: choiceButton
                    required property var modelData
                    readonly property string accentSource: modelData.value
                    implicitWidth: choiceLabel.implicitWidth + Theme.spacingM * 2
                    implicitHeight: Theme.px(30)
                    framed: true
                    active: row.accentMode === accentSource || activeFocus
                    activeFocusOnTab: true
                    passWheel: true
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
                        id: choiceLabel
                        anchors.centerIn: parent
                        text: choiceButton.modelData.label
                    }
                }
            }
        }

        // Choice: one segmented button per value in `choices`
        RowLayout {
            visible: row.modelData.kind === "choice" && !row.stackedChoice
            Layout.fillWidth: true
            spacing: Theme.spacingXs
            Repeater {
                model: row.modelData.kind === "choice" && !row.stackedChoice ? row.modelData.choices : []
                ChoiceButton {}
            }
            Item {
                Layout.fillWidth: true
            }
        }

        // Reset
        Item {
            implicitWidth: Theme.px(30)
            implicitHeight: Theme.px(30)
            IconButton {
                anchors.fill: parent
                enabled: row.isModified
                opacity: enabled ? 1 : Theme.dim(0.5)
                radius: Theme.radiusFull
                codepoint: Icons.restore
                icon.color: Theme.textSurfaceVariant
                activeFocusOnTab: true
                active: activeFocus
                Accessible.name: qsTr("Restore %1 to default").arg(row.modelData.label)
                onClicked: {
                    numberEditor.cancelEditing();
                    slider.pendingValue = -1;
                    Settings.reset(row.modelData.key);
                }
            }
        }
    }

    Flow {
        id: wrappedChoices
        visible: row.stackedChoice
        anchors.top: controls.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.spacingM
        anchors.rightMargin: Theme.spacingM
        spacing: Theme.spacingXs

        Repeater {
            model: row.stackedChoice ? row.modelData.choices : []
            ChoiceButton {}
        }
    }

    // Lazily loaded font list dropdown.
    Loader {
        id: fontPickerLoader
        active: row.modelData.kind === "font" && row.fontListOpen
        anchors.top: controls.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.spacingM
        anchors.rightMargin: Theme.spacingM
        height: active ? Theme.px(260) : 0
        sourceComponent: Component {
            SettingsFontPicker {
                savedFont: row.savedFont
                savedFontMissing: row.savedFontMissing
                onPicked: family => row.pickFont(family)
                onClosed: row.fontListOpen = false
            }
        }
    }

    RowLayout {
        id: customControls
        visible: row.modelData.kind === "accent" && row.accentMode === "custom"
        anchors.top: controls.bottom
        anchors.topMargin: Theme.spacingS
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.spacingM
        anchors.rightMargin: Theme.spacingM
        height: Theme.px(34)
        spacing: Theme.spacingS

        TextField {
            id: hexInput
            Layout.fillWidth: true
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
            implicitWidth: Theme.px(30)
            implicitHeight: Theme.px(30)
            radius: Theme.radiusFull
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
        anchors.top: customControls.bottom
        anchors.topMargin: Theme.spacingS
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.spacingM
        anchors.rightMargin: Theme.spacingM
        height: row.colorPickerOpen ? Theme.px(150) : 0
        sourceComponent: Component {
            SettingsAccentPicker {
                onEyedropperStarted: row.pickingScreenColor = true
                onEyedropperFinished: row.pickingScreenColor = false
            }
        }
    }
}

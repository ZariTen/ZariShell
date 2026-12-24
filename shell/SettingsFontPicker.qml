pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import "Icons.js" as Icons

// Searchable list of installed font families opened under a "font" SettingsRow.
ColumnLayout {
    id: picker

    property string savedFont: ""
    property bool savedFontMissing: false
    property string fontFilter: ""

    signal picked(string family)
    signal closed()

    readonly property var installedFonts: uniqueSorted(Qt.fontFamilies())
    readonly property var fontChoices: {
        var needle = fontFilter.trim().toLowerCase();
        var families = savedFontMissing ? [savedFont].concat(installedFonts) : installedFonts;
        var choices = needle === "" ? [{ family: "", label: qsTr("%1 (default)").arg(Theme.defaultFont) }] : [];
        families.forEach(family => {
            if (needle === "" || family.toLowerCase().indexOf(needle) >= 0)
                choices.push({ family: family, label: family });
        });
        return choices;
    }

    function uniqueSorted(names) {
        var seen = {};
        var unique = [];
        names.forEach(name => {
            var trimmed = String(name).trim();
            if (trimmed !== "" && !seen[trimmed.toLowerCase()]) {
                seen[trimmed.toLowerCase()] = true;
                unique.push(trimmed);
            }
        });
        return unique.sort((first, second) => first.localeCompare(second));
    }

    spacing: Theme.spacingXs

    Component.onCompleted: {
        filterInput.focusInput();
        var selectedIndex = fontChoices.findIndex(choice => choice.family.toLowerCase() === savedFont.toLowerCase());
        fontList.positionViewAtIndex(Math.max(0, selectedIndex), ListView.Center);
    }

    TextField {
        id: filterInput
        Layout.fillWidth: true
        implicitHeight: Theme.px(30)
        placeholder: (picker.installedFonts.length === 1 ? qsTr("Search %1 installed font") : qsTr("Search %1 installed fonts")).arg(picker.installedFonts.length)
        onTextChanged: picker.fontFilter = text
        onAccepted: if (picker.fontChoices.length > 0) picker.picked(picker.fontChoices[0].family)
        Keys.onEscapePressed: picker.closed()
    }

    ListView {
        id: fontList
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.bottomMargin: Theme.spacingS
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: picker.fontChoices

        delegate: Button {
            id: fontChoice
            required property var modelData
            readonly property bool selected: modelData.family.toLowerCase() === picker.savedFont.toLowerCase()
            width: ListView.view.width
            implicitHeight: Theme.px(32)
            active: selected
            passWheel: true
            onClicked: picker.picked(modelData.family)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingS
                anchors.rightMargin: Theme.spacingS
                spacing: Theme.spacingS
                StyledText {
                    Layout.fillWidth: true
                    text: fontChoice.modelData.label
                    font.family: fontChoice.modelData.family !== "" ? fontChoice.modelData.family : Theme.defaultFont
                    font.italic: fontChoice.modelData.family === ""
                }
                StyledText {
                    visible: fontChoice.selected && picker.savedFontMissing
                    text: qsTr("not installed")
                    color: Theme.textPanelError
                    font.pixelSize: Theme.fontSmall
                }
                MdIcon {
                    opacity: fontChoice.selected ? 1 : 0
                    codepoint: Icons.check
                    color: Theme.accent
                }
            }
        }

        StyledText {
            anchors.centerIn: parent
            visible: fontList.count === 0
            text: qsTr("No installed font matches")
            color: Theme.textSurfaceVariant
        }
    }
}

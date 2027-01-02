pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs

// Titled card grouping related SettingsRow controls with reactive dividers
// and group-wide numeric edit cancellation.
ColumnLayout {
    id: group

    property string title: ""
    property string subtitle: ""
    property var rows: []

    readonly property int visibleRowCount: {
        var count = 0;
        for (var i = 0; i < rows.length; i++) {
            if (isRowAvailable(rows[i]))
                count++;
        }
        return count;
    }

    Layout.fillWidth: true
    spacing: Theme.spacingXs
    visible: visibleRowCount > 0

    function isRowAvailable(rowSpec) {
        if (!rowSpec)
            return false;
        var condition = rowSpec.visibleWhen || "";
        if (condition === "barFloating")
            return Theme.barFloating;
        if (condition === "workspaceBoxes")
            return Theme.workspaceBoxes;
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

    function hasAvailableBefore(rowIndex) {
        for (var i = 0; i < rowIndex; i++) {
            if (isRowAvailable(rows[i]))
                return true;
        }
        return false;
    }

    function cancelEdits() {
        for (var i = 0; i < rowRepeater.count; i++) {
            var item = rowRepeater.itemAt(i);
            if (item)
                item.cancelEditing();
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: Theme.spacingXs
        Layout.rightMargin: Theme.spacingXs
        visible: group.title !== ""
        spacing: Theme.spacingS

        StyledText {
            text: group.title
            font.pixelSize: Theme.fontSmall
            font.weight: Font.DemiBold
            color: Theme.textSurfaceVariant
        }

        StyledText {
            Layout.fillWidth: true
            visible: group.subtitle !== ""
            text: group.subtitle
            font.pixelSize: Theme.fontSmall
            horizontalAlignment: Text.AlignRight
            color: Theme.textSurfaceVariant
        }
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: content.implicitHeight

        Surface {
            anchors.fill: parent
            radius: Theme.radiusLarge
            color: Theme.surfaceContainer
            shadow: false
        }

        ColumnLayout {
            id: content
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 0

            Repeater {
                id: rowRepeater
                model: group.rows

                delegate: SettingsRow {
                    id: settingsRow
                    required property int index

                    Divider {
                        visible: settingsRow.available && group.hasAvailableBefore(settingsRow.index)
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: Theme.spacingM
                        anchors.rightMargin: Theme.spacingM
                    }
                }
            }
        }
    }
}

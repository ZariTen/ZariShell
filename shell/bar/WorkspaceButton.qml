import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs

// Bar Hyprland workspace indicator supporting dots, numbers, pills, diamonds, and boxes styles.
Button {
    id: root

    required property var modelData
    readonly property var toplevels: modelData && modelData.toplevels && modelData.toplevels.values ? modelData.toplevels.values : []
    readonly property bool occupied: toplevels.length > 0
    readonly property bool numbered: Theme.workspaceStyle === "numbers"
    readonly property bool boxed: Theme.workspaceBoxes
    readonly property bool showBoxNumbers: boxed && Theme.workspaceBoxNumbers && modelData && modelData.name !== ""
    readonly property int boxIconSize: Math.max(Theme.px(11), Math.min(Theme.iconPx(14), Theme.barItemHeight - Theme.px(10)))
    readonly property int boxSpacing: Math.max(Theme.px(2), Theme.spacingXs)
    readonly property int boxPadding: Math.max(Theme.px(4), Math.round((Theme.barItemHeight - boxIconSize) / 2))
    readonly property int boxAppCount: boxApps.count
    readonly property int boxIconsSpan: boxAppCount > 0 ? boxAppCount * boxIconSize + (boxAppCount - 1) * boxSpacing : 0
    readonly property int boxLabelGap: boxAppCount > 0 ? boxSpacing + Theme.px(2) : 0
    readonly property int boxContentWidth: {
        if (!boxed)
            return 0;
        var labelWidth = showBoxNumbers ? Math.ceil(boxLabel.implicitWidth) : 0;
        if (showBoxNumbers && boxAppCount > 0)
            return labelWidth + boxLabelGap + boxIconsSpan;
        return showBoxNumbers ? labelWidth : boxIconsSpan;
    }
    readonly property int boxContentHeight: {
        if (!boxed)
            return 0;
        var labelHeight = showBoxNumbers ? Math.ceil(boxLabel.implicitHeight) : 0;
        if (showBoxNumbers && boxAppCount > 0)
            return labelHeight + boxLabelGap + boxIconsSpan;
        return showBoxNumbers ? labelHeight : boxIconsSpan;
    }

    Layout.alignment: Qt.AlignCenter
    implicitWidth: {
        if (Theme.barVertical)
            return Theme.barItemHeight;
        if (boxed)
            return Math.max(Theme.barItemHeight, boxContentWidth + boxPadding * 2);
        if (numbered)
            return Math.max(Theme.px(active ? 38 : 28), label.implicitWidth + Theme.spacingS * 2);
        return Theme.barItemHeight;
    }
    implicitHeight: {
        if (!Theme.barVertical)
            return Theme.barItemHeight;
        if (boxed)
            return Math.max(Theme.barItemHeight, boxContentHeight + boxPadding * 2);
        if (numbered)
            return Math.max(Theme.barItemHeight, Theme.px(active ? 34 : 26), label.implicitHeight + Theme.spacingXs * 2);
        return Theme.barItemHeight;
    }
    active: modelData.active
    framed: boxed
    tint: modelData.urgent ? Theme.error : Theme.highlight
    restyleContent: !boxed && !modelData.urgent
    onClicked: modelData.activate()

    Accessible.name: qsTr("Workspace %1").arg(modelData.name)
    Accessible.description: modelData.urgent ? "Urgent" : active ? "Active" : occupied ? "Occupied" : "Empty"

    Behavior on implicitWidth {
        enabled: !Theme.barVertical && !Theme.reduceMotion
        NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.emphasized }
    }

    Behavior on implicitHeight {
        enabled: Theme.barVertical && !Theme.reduceMotion
        NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.emphasized }
    }

    // Urgency stays visible even when the theme ignores tint or restyles content.
    plainContent: Rectangle {
        objectName: "workspaceUrgency"
        visible: root.modelData.urgent
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: Theme.px(3)
        anchors.rightMargin: Theme.px(3)
        width: Theme.px(6)
        height: width
        radius: height / 2
        color: Theme.error
        border.width: Math.max(1, Theme.px(1))
        border.color: Theme.surface
    }

    StyledText {
        id: label
        objectName: "workspaceLabel"
        anchors.centerIn: parent
        visible: root.numbered
        width: Theme.barVertical ? Math.max(Theme.px(12), Theme.barItemHeight - Theme.px(4)) : implicitWidth
        horizontalAlignment: Text.AlignHCenter
        fontSizeMode: Theme.barVertical ? Text.HorizontalFit : Text.FixedSize
        minimumPixelSize: Theme.px(8)
        elide: Text.ElideNone
        text: root.modelData.name
        color: root.modelData.urgent && !root.active ? Theme.error : Theme.textSurface
        font.weight: root.active ? Font.Bold : Font.Normal
        opacity: root.active || root.occupied || root.hovered || root.modelData.urgent ? 1 : Theme.dim(0.5)
    }

    Rectangle {
        objectName: "workspaceMarker"
        anchors.centerIn: parent
        visible: !root.numbered && !root.boxed
        width: Theme.workspaceStyle === "pills"
            ? (Theme.barVertical ? Theme.px(6) : Math.min(Theme.px(root.active ? 20 : 12), Math.max(Theme.px(8), root.implicitWidth - Theme.px(6))))
            : Theme.px(root.active ? 10 : 7)
        height: Theme.workspaceStyle === "pills"
            ? (Theme.barVertical ? Math.min(Theme.px(root.active ? 20 : 12), Math.max(Theme.px(8), root.implicitHeight - Theme.px(6))) : Theme.px(6))
            : width
        radius: Theme.workspaceStyle === "diamonds" ? 0 : Math.min(width, height) / 2
        rotation: Theme.workspaceStyle === "diamonds" ? 45 : 0
        color: root.modelData.urgent && !root.active ? Theme.error : root.active ? Theme.accent : root.occupied ? Theme.textSurface : "transparent"
        border.width: root.active || root.occupied || root.modelData.urgent ? 0 : Math.max(1, Theme.px(1))
        border.color: Theme.outline
        opacity: root.active || root.occupied || root.hovered || root.modelData.urgent ? 1 : Theme.dim(0.5)
    }

    Rectangle {
        objectName: "workspaceOccupied"
        visible: root.numbered && root.occupied && !root.active
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.min(Theme.spacingXs, Theme.px(3))
        width: Math.min(Theme.px(10), Theme.barItemHeight - Theme.px(8))
        height: Theme.px(2)
        radius: Theme.radiusFull
        color: root.modelData.urgent ? Theme.error : Theme.accent
    }

    // Boxes style: side-by-side small app icons (and optional workspace number),
    // clipped inside the box edge while the box animates wider or narrower.
    Item {
        id: boxClip
        anchors.fill: parent
        anchors.margins: 1
        clip: true
        visible: root.boxed

        GridLayout {
            id: boxContent
            objectName: "workspaceBoxContent"
            anchors.centerIn: parent
            columns: Theme.barVertical ? 1 : 999
            rowSpacing: root.boxSpacing
            columnSpacing: root.boxSpacing

            StyledText {
                id: boxLabel
                objectName: "workspaceBoxLabel"
                visible: root.showBoxNumbers
                Layout.alignment: Qt.AlignCenter
                Layout.preferredWidth: Theme.barVertical ? Math.max(Theme.px(12), Theme.barItemHeight - Theme.px(4)) : -1
                Layout.rightMargin: !Theme.barVertical && root.occupied ? Theme.px(2) : 0
                Layout.bottomMargin: Theme.barVertical && root.occupied ? Theme.px(2) : 0
                horizontalAlignment: Text.AlignHCenter
                fontSizeMode: Theme.barVertical ? Text.HorizontalFit : Text.FixedSize
                minimumPixelSize: Theme.px(8)
                elide: Text.ElideNone
                text: root.modelData.name
                font.pixelSize: Math.min(Theme.fontSmall, Math.max(Theme.px(8), Theme.barItemHeight - Theme.px(8)))
                font.weight: root.active ? Font.Bold : Font.Normal
                color: root.modelData.urgent && !root.active ? Theme.error : (root.active ? Theme.textSurface : Theme.textSurfaceVariant)
                opacity: root.active || root.occupied || root.hovered || root.modelData.urgent ? 1 : Theme.dim(0.5)
            }

            Repeater {
                id: boxApps
                objectName: "workspaceBoxApps"
                model: ScriptModel {
                    values: root.boxed ? root.toplevels : []
                }

                delegate: Item {
                    id: appIconSlot
                    required property var modelData
                    readonly property string appId: {
                        if (!modelData)
                            return "";
                        if (modelData.wayland && modelData.wayland.appId)
                            return modelData.wayland.appId;
                        if (modelData.lastIpcObject)
                            return modelData.lastIpcObject.class || modelData.lastIpcObject.initialClass || "";
                        return "";
                    }
                    readonly property var desktopEntry: appId !== "" ? DesktopEntries.heuristicLookup(appId) : null
                    readonly property string iconName: desktopEntry ? desktopEntry.icon : appId
                    readonly property string iconPath: {
                        if (iconName === "")
                            return "";
                        var resolved = Quickshell.iconPath(iconName, true);
                        if (resolved !== "")
                            return resolved;
                        var lower = iconName.toLowerCase();
                        return lower !== iconName ? Quickshell.iconPath(lower, true) : "";
                    }

                    objectName: "workspaceBoxAppIcon"
                    Layout.alignment: Qt.AlignCenter
                    implicitWidth: root.boxIconSize
                    implicitHeight: root.boxIconSize

                    IconImage {
                        id: appIcon
                        anchors.centerIn: parent
                        implicitSize: root.boxIconSize
                        visible: appIconSlot.iconPath !== "" && status === Image.Ready
                        source: appIconSlot.iconPath
                        asynchronous: true
                    }

                    MdIcon {
                        anchors.centerIn: parent
                        visible: !appIcon.visible
                        codepoint: Icons.application
                        font.pixelSize: root.boxIconSize
                        color: Theme.textSurfaceVariant
                    }
                }
            }
        }
    }
}

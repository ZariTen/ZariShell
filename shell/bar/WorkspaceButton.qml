import QtQuick
import QtQuick.Layouts
import qs

// Bar Hyprland workspace indicator supporting dots, numbers, pills, and diamonds styles.
Button {
    id: root

    required property var modelData
    readonly property bool occupied: modelData.toplevels.values.length > 0
    readonly property bool numbered: Theme.workspaceStyle === "numbers"

    Layout.alignment: Qt.AlignCenter
    implicitWidth: Theme.barVertical
        ? Theme.barItemHeight
        : (numbered ? Math.max(Theme.px(active ? 38 : 28), label.implicitWidth + Theme.spacingS * 2) : Theme.barItemHeight)
    implicitHeight: Theme.barVertical
        ? (numbered ? Math.max(Theme.barItemHeight, Theme.px(active ? 34 : 26), label.implicitHeight + Theme.spacingXs * 2) : Theme.barItemHeight)
        : Theme.barItemHeight
    active: modelData.active
    tint: modelData.urgent ? Theme.error : Theme.highlight
    restyleContent: !modelData.urgent
    onClicked: modelData.activate()

    Accessible.name: qsTr("Workspace %1").arg(modelData.name)
    Accessible.description: modelData.urgent ? "Urgent" : active ? "Active" : occupied ? "Occupied" : "Empty"

    Behavior on implicitWidth {
        enabled: !Theme.barVertical
        NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.emphasized }
    }

    Behavior on implicitHeight {
        enabled: Theme.barVertical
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
        visible: !root.numbered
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
}

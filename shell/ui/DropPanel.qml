import QtQuick
import QtQuick.Layouts
import qs

// Generic drop-down / flyout panel on the focused monitor, opened via ShellState.panel.
// align: "left" | "center" | "right" aligns along the bar's axis (left/top,
// center, right/bottom) next to the bar edge; centered: true makes it a
// dimmed, centered dialog. Children go into a ColumnLayout.
ModalLayer {
    id: panel

    property string name
    property string align: "right"
    property real anchorCenter: -1
    property bool centered: false
    property int cardWidth: Theme.widthPx(360)
    property real maxHeight: 0          // 0 = fit content; > 0 = clamp card height
    property real headerHeight: Theme.px(44)
    property bool canGoBack: false      // Escape steps back (signal back) instead of closing
    default property alias content: column.data
    readonly property bool open: ShellState.panel === name
    property alias spacing: column.spacing

    signal back

    active: open
    keepVisible: card.opacity > 0
    scrimVisible: centered

    onOpenChanged: if (open) card.forceActiveFocus()
    Component.onCompleted: if (open) card.forceActiveFocus()

    Item {
        id: card
        objectName: "dropPanelCard"

        readonly property real boundsWidth: panel.visible && panel.width > 0 ? panel.width : (panel.screen ? panel.screen.width : panel.width)
        readonly property real boundsHeight: panel.visible && panel.height > 0 ? panel.height : (panel.screen ? panel.screen.height : panel.height)
        readonly property real naturalHeight: column.implicitHeight + Theme.spacingL * 2
        readonly property real maxAvailableWidth: Math.max(Theme.px(200), boundsWidth - Theme.barInsetLeft - Theme.barInsetRight - Theme.gap * 2)
        property real slideOffset: panel.open ? 0 : 14
        readonly property real slideX: panel.centered ? 0
            : Theme.barPosition === "left" ? -slideOffset
            : Theme.barPosition === "right" ? slideOffset : 0
        readonly property real slideY: panel.centered ? -slideOffset
            : Theme.barPosition === "bottom" ? slideOffset
            : Theme.barPosition === "top" ? -slideOffset : 0

        readonly property real restX: {
            if (panel.centered)
                return (boundsWidth - width) / 2;
            if (Theme.barPosition === "left")
                return Theme.barSpace + Theme.gap;
            if (Theme.barPosition === "right")
                return Math.max(Theme.gap, boundsWidth - Theme.barSpace - Theme.gap - width);
            if (panel.anchorCenter >= 0)
                return Theme.clamp(panel.anchorCenter - width / 2, Theme.gap, Math.max(Theme.gap, boundsWidth - width - Theme.gap));
            if (panel.align === "left")
                return Theme.gap;
            if (panel.align === "center")
                return (boundsWidth - width) / 2;
            return Math.max(Theme.gap, boundsWidth - width - Theme.gap);
        }

        readonly property real restY: {
            if (panel.centered)
                return (boundsHeight - height) / 2;
            if (Theme.barPosition === "top")
                return Theme.barSpace + Theme.gap;
            if (Theme.barPosition === "bottom")
                return Math.max(Theme.gap, boundsHeight - Theme.barSpace - Theme.gap - height);
            if (panel.anchorCenter >= 0)
                return Theme.clamp(panel.anchorCenter - height / 2, Theme.gap, Math.max(Theme.gap, boundsHeight - height - Theme.gap));
            if (panel.align === "left")
                return Theme.gap;
            if (panel.align === "center")
                return Theme.clamp((boundsHeight - height) / 2, Theme.gap, Math.max(Theme.gap, boundsHeight - height - Theme.gap));
            return Math.max(Theme.gap, boundsHeight - height - Theme.gap);
        }

        x: restX + slideX
        y: restY + slideY
        width: boundsWidth > 0 ? Math.min(panel.cardWidth, maxAvailableWidth) : panel.cardWidth
        height: panel.maxHeight > 0 ? Math.min(panel.maxHeight, naturalHeight) : naturalHeight
        opacity: panel.open ? 1 : 0
        scale: panel.centered ? (panel.open ? 1 : 0.95) : 1
        focus: true
        Keys.onEscapePressed: panel.canGoBack ? panel.back() : ShellState.close()

        Behavior on opacity { NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.standard } }
        Behavior on height { NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutCubic } }
        Behavior on slideOffset { NumberAnimation { duration: Theme.durLong; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.emphasized } }
        Behavior on scale { NumberAnimation { duration: Theme.durLong; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.emphasized } }

        Surface {
            anchors.fill: parent
            color: Theme.panel
            headerHeight: panel.headerHeight
        }

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: column
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: panel.maxHeight > 0 ? parent.bottom : undefined
            anchors.margins: Theme.spacingL
            spacing: Theme.spacingM
        }
    }
}

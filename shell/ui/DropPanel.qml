import QtQuick
import QtQuick.Layouts
import qs

// Generic drop-down panel on the focused monitor, opened via ShellState.panel.
// align: "left" | "center" | "right" drops it under the bar; centered: true
// makes it a dimmed, centered dialog. Children go into a ColumnLayout.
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

        readonly property real restY: panel.centered ? (panel.height - height) / 2 : Theme.barSpace + Theme.gap
        readonly property real naturalHeight: column.implicitHeight + Theme.spacingL * 2

        x: {
            if (panel.anchorCenter >= 0 && !panel.centered)
                return Theme.clamp(panel.anchorCenter - width / 2, Theme.gap, panel.width - width - Theme.gap);
            if (panel.align === "left")
                return Theme.gap;
            if (panel.align === "center" || panel.centered)
                return (panel.width - width) / 2;
            return panel.width - width - Theme.gap;
        }
        y: restY + (panel.open ? 0 : -14)
        width: panel.cardWidth
        height: panel.maxHeight > 0 ? Math.min(panel.maxHeight, naturalHeight) : naturalHeight
        opacity: panel.open ? 1 : 0
        scale: panel.centered ? (panel.open ? 1 : 0.95) : 1
        focus: true
        Keys.onEscapePressed: panel.canGoBack ? panel.back() : ShellState.close()

        Behavior on opacity { NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.standard } }
        Behavior on height { NumberAnimation { duration: Theme.durMedium; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: Theme.durLong; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.emphasized } }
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

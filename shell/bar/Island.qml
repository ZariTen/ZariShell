import QtQuick
import QtQuick.Layouts
import qs

// A row of bar content. Plain (no surface of its own) since the taskbar
// strip is already a surface; `framed` gives it a recessed tray look.
Rectangle {
    default property alias content: row.data
    property alias spacing: row.spacing
    property bool framed: false
    readonly property int padding: framed ? Theme.spacingXs : 0

    implicitWidth: row.implicitWidth + padding * 2
    implicitHeight: framed ? Theme.barTrayHeight : Theme.barItemHeight
    radius: Theme.radius
    color: framed ? Theme.inset : "transparent"
    border.width: framed ? 1 : 0
    border.color: Theme.insetEdge

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Theme.spacingXs
    }
}

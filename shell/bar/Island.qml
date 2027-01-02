import QtQuick
import QtQuick.Layouts
import qs

// A row or column of bar content. Plain (no surface of its own) since the
// taskbar strip is already a surface; `framed` gives it a recessed tray look.
Rectangle {
    id: island

    default property alias content: layout.data
    property int spacing: Theme.spacingXs
    property bool framed: false
    property bool vertical: Theme.barVertical
    readonly property int padding: framed ? Theme.spacingXs : 0
    readonly property int crossSize: framed ? Theme.barTrayHeight : Theme.barItemHeight

    implicitWidth: vertical ? crossSize : layout.implicitWidth + padding * 2
    implicitHeight: vertical ? layout.implicitHeight + padding * 2 : crossSize
    radius: Theme.radius
    color: framed ? Theme.inset : "transparent"
    border.width: framed ? 1 : 0
    border.color: Theme.insetEdge

    GridLayout {
        id: layout
        anchors.centerIn: parent
        columns: island.vertical ? 1 : 999
        rowSpacing: island.spacing
        columnSpacing: island.spacing
    }
}

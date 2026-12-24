import QtQuick
import qs

// Large display clock + date header shared by the lock screen and greeter.
Column {
    id: clock

    property color dateColor: Theme.textSoft

    anchors.horizontalCenter: parent.horizontalCenter
    spacing: 0

    layer.enabled: layer.effect !== null
    layer.effect: Theme.effect("Glow")

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: ClockFormat.time(ClockFormat.now)
        color: Theme.textSurface
        font.family: Theme.font
        font.pixelSize: Theme.fontDisplay
        font.weight: Theme.fontDisplayWeight
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: ClockFormat.date(ClockFormat.now, true)
        color: clock.dateColor
        font.family: Theme.font
        font.pixelSize: Theme.fontHeadline
    }
}

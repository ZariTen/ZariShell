import QtQuick
import QtQuick.Layouts
import "Icons.js" as Icons

// The output control is shared between Quick Settings and its Sound page.
RowLayout {
    id: row

    property var sink: null
    property bool showDetails: false
    readonly property var audio: sink?.ready ? sink.audio : null
    signal details

    Layout.fillWidth: true
    visible: showDetails || !!audio
    spacing: Theme.spacingS

    IconButton {
        visible: !!row.audio
        activeFocusOnTab: true
        framed: activeFocus
        Accessible.role: Accessible.Button
        Accessible.name: row.audio?.muted ? qsTr("Unmute output") : qsTr("Mute output")
        Accessible.onPressAction: clicked(null)
        Keys.onReturnPressed: clicked(null)
        Keys.onEnterPressed: clicked(null)
        Keys.onSpacePressed: clicked(null)
        codepoint: ShellState.sinkGlyph(row.sink)
        onClicked: if (row.audio) row.audio.muted = !row.audio.muted
    }

    Slider {
        Layout.fillWidth: true
        visible: !!row.audio
        activeFocusOnTab: true
        Accessible.role: Accessible.Slider
        Accessible.name: qsTr("Output volume")
        value: row.audio && !row.audio.muted ? Math.min(1, row.audio.volume) : 0
        onMoved: ratio => {
            var audio = row.audio;
            if (audio) {
                audio.muted = false;
                audio.volume = ratio;
            }
        }
        Keys.onLeftPressed: if (value > 0 && row.audio) moved(Math.max(0, row.audio.volume - 0.05))
        Keys.onRightPressed: if (value < 1) moved(Math.min(1, value + 0.05))
    }

    StyledText {
        visible: !!row.audio
        Layout.minimumWidth: Theme.px(40)
        horizontalAlignment: Text.AlignRight
        text: row.audio?.muted ? qsTr("Muted") : qsTr("%1%").arg(Math.round((row.audio?.volume ?? 0) * 100))
        font.pixelSize: Theme.fontSmall
        color: Theme.textSurfaceVariant
    }

    StyledText {
        visible: row.showDetails && !row.audio
        Layout.fillWidth: true
        text: qsTr("No active sound output")
        color: Theme.textSurfaceVariant
    }

    IconButton {
        visible: row.showDetails
        activeFocusOnTab: true
        framed: activeFocus
        Accessible.role: Accessible.Button
        Accessible.name: qsTr("Sound details")
        Accessible.onPressAction: clicked(null)
        Keys.onReturnPressed: clicked(null)
        Keys.onEnterPressed: clicked(null)
        Keys.onSpacePressed: clicked(null)
        codepoint: Icons.chevronRight
        onClicked: row.details()
    }
}

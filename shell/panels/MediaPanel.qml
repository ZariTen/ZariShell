import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import qs

// Dropdown media player under the bar's media button.
Scope {
    id: root

    // -- State and derived properties ---------------------------------------
    readonly property bool open: ShellState.panel === "media"
    readonly property alias window: panel
    property var player: ShellState.player
    readonly property var players: Mpris.players.values

    // Per-player volume via MPRIS (slider hidden when the player lacks it).
    readonly property bool hasVolume: player !== null && player.volumeSupported && player.canControl
    readonly property real volume: hasVolume ? player.volume : 0
    readonly property bool muted: hasVolume && player.volume <= 0
    property real restoreVolume: 0.5

    // -- Helper functions ---------------------------------------------------
    function setVolume(volumeLevel) {
        if (hasVolume)
            player.volume = Theme.clamp(volumeLevel, 0, 1);
    }

    function toggleMute() {
        if (!hasVolume)
            return;
        if (player.volume > 0) {
            restoreVolume = player.volume;
            player.volume = 0;
        } else {
            player.volume = restoreVolume > 0 ? restoreVolume : 0.5;
        }
    }

    function formatDuration(seconds) {
        if (!isFinite(seconds) || seconds < 0)
            seconds = 0;
        var totalSeconds = Math.floor(seconds);
        var hours = Math.floor(totalSeconds / 3600);
        var minutes = Math.floor((totalSeconds % 3600) / 60);
        var remainingSeconds = totalSeconds % 60;
        var paddedMinutes = hours > 0 && minutes < 10 ? "0" + minutes : "" + minutes;
        return (hours > 0 ? hours + ":" : "") + paddedMinutes + ":" + (remainingSeconds < 10 ? "0" : "") + remainingSeconds;
    }

    function nextLoopState(loopState) {
        if (loopState === MprisLoopState.None)
            return MprisLoopState.Playlist;
        if (loopState === MprisLoopState.Playlist)
            return MprisLoopState.Track;
        return MprisLoopState.None;
    }

    function loopStateGlyph(loopState) {
        if (!root.player || loopState === MprisLoopState.None)
            return Icons.repeatOff;
        if (loopState === MprisLoopState.Track)
            return Icons.repeatOnce;
        return Icons.repeat;
    }

    // -- Visual tree --------------------------------------------------------
    DropPanel {
        id: panel
        name: "media"
        align: "center"
        cardWidth: Theme.widthPx(440)

        PanelHeader {
            codepoint: Icons.music
            title: root.player ? (ShellState.mediaText(root.player.identity) || qsTr("Media")) : qsTr("Nothing playing")
        }

        // Player switcher (only with several players)
        Flow {
            Layout.fillWidth: true
            visible: root.players.length > 1
            spacing: Theme.spacingXs

            Repeater {
                model: root.players

                delegate: Button {
                    id: chip
                    required property var modelData
                    readonly property real maxChipTextWidth: Theme.widthPx(200)
                    implicitWidth: Math.min(Math.ceil(chipText.implicitWidth), maxChipTextWidth) + Theme.spacingM * 2
                    implicitHeight: Theme.px(26)
                    framed: true
                    active: modelData === root.player
                    onClicked: ShellState.chosenPlayer = chip.modelData

                    StyledText {
                        id: chipText
                        anchors.fill: parent
                        anchors.leftMargin: Theme.spacingM
                        anchors.rightMargin: Theme.spacingM
                        horizontalAlignment: Text.AlignHCenter
                        maximumLineCount: 1
                        textFormat: Text.PlainText
                        text: (chip.modelData.isPlaying ? "\u25b6 " : "") + (ShellState.mediaText(chip.modelData.identity) || qsTr("Player"))
                        font.pixelSize: Theme.fontSmall
                    }
                }
            }
        }

        // Art + metadata
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingL

            Item {
                implicitWidth: Theme.px(128)
                implicitHeight: Theme.px(128)

                Surface {
                    anchors.fill: parent
                    radius: Theme.radiusLarge
                    visible: !art.visible

                    MdIcon {
                        anchors.centerIn: parent
                        codepoint: Icons.music
                        font.pixelSize: Theme.iconPx(56)
                        color: Theme.accent
                    }
                }

                Frame {
                    id: art
                    anchors.fill: parent
                    visible: artImage.status === Image.Ready
                    radius: Theme.radiusLarge
                    color: "transparent"
                    bordered: true

                    Image {
                        id: artImage
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize.width: 256
                        sourceSize.height: 256
                        source: root.open && root.player ? root.player.trackArtUrl : ""
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: Theme.px(2)

                StyledText {
                    Layout.fillWidth: true
                    text: root.player ? (ShellState.mediaText(root.player.trackTitle) || qsTr("Unknown title")) : ""
                    textFormat: Text.PlainText
                    font.pixelSize: Theme.fontTitle + 2
                    font.weight: Font.Bold
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.player ? ShellState.mediaText(root.player.trackArtist) : ""
                    textFormat: Text.PlainText
                    maximumLineCount: 1
                    color: Theme.accent
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.player ? ShellState.mediaText(root.player.trackAlbum) : ""
                    textFormat: Text.PlainText
                    maximumLineCount: 1
                    color: Theme.textSurfaceVariant
                    font.pixelSize: Theme.fontSmall + 1
                }
            }
        }

        // Seek bar
        ColumnLayout {
            Layout.fillWidth: true
            visible: root.player !== null && root.player.lengthSupported && root.player.length > 0
            spacing: Theme.px(2)

            Slider {
                id: seek
                Layout.fillWidth: true
                implicitHeight: Theme.px(12)
                tone: "accent"
                interactive: root.player !== null && root.player.canSeek
                value: root.player && root.player.length > 0 ? Math.min(1, root.player.position / root.player.length) : 0
                onReleased: ratio => {
                    if (root.player && root.player.canSeek)
                        root.player.position = ratio * root.player.length;
                }
            }

            RowLayout {
                Layout.fillWidth: true
                StyledText {
                    Layout.fillWidth: true
                    text: root.formatDuration(root.player ? (seek.pressed ? seek.shown * root.player.length : root.player.position) : 0)
                    font.pixelSize: Theme.fontSmall
                    color: Theme.textSurfaceVariant
                }
                StyledText {
                    text: root.formatDuration(root.player ? root.player.length : 0)
                    font.pixelSize: Theme.fontSmall
                    color: Theme.textSurfaceVariant
                }
            }
        }

        // Per-player volume (MPRIS)
        RowLayout {
            Layout.fillWidth: true
            visible: root.hasVolume
            spacing: Theme.spacingS

            IconButton {
                codepoint: ShellState.volumeGlyph(root.volume, root.muted)
                icon.color: root.muted ? Theme.outline : Theme.textSurface
                onClicked: root.toggleMute()
            }

            Slider {
                id: volSlider
                Layout.fillWidth: true
                value: root.volume
                onMoved: ratio => root.setVolume(ratio)
            }

            StyledText {
                Layout.preferredWidth: Theme.px(40)
                horizontalAlignment: Text.AlignRight
                text: root.muted ? qsTr("Muted") : Math.round((volSlider.pressed ? volSlider.shown : root.volume) * 100) + "%"
                font.pixelSize: Theme.fontSmall
                color: Theme.textSurfaceVariant
            }
        }

        // Transport controls
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theme.spacingS

            IconButton {
                visible: root.player !== null && root.player.shuffleSupported
                implicitWidth: Theme.px(34)
                active: root.player !== null && root.player.shuffle
                codepoint: active ? Icons.shuffle : Icons.shuffleDisabled
                icon.color: active ? Theme.accent : Theme.textSurfaceVariant
                onClicked: root.player.shuffle = !root.player.shuffle
            }

            IconButton {
                implicitWidth: Theme.px(44)
                implicitHeight: Theme.px(40)
                framed: true
                enabled: root.player !== null && root.player.canGoPrevious
                opacity: enabled ? 1 : Theme.dim(0.4)
                codepoint: Icons.skipPrevious
                icon.font.pixelSize: Theme.iconPx(22)
                onClicked: root.player.previous()
            }

            IconButton {
                implicitWidth: Theme.px(56)
                implicitHeight: Theme.px(48)
                framed: true
                active: true
                enabled: root.player !== null && root.player.canTogglePlaying
                opacity: enabled ? 1 : Theme.dim(0.4)
                codepoint: root.player && root.player.isPlaying ? Icons.pause : Icons.play
                icon.font.pixelSize: Theme.iconPx(28)
                onClicked: root.player.togglePlaying()
            }

            IconButton {
                implicitWidth: Theme.px(44)
                implicitHeight: Theme.px(40)
                framed: true
                enabled: root.player !== null && root.player.canGoNext
                opacity: enabled ? 1 : Theme.dim(0.4)
                codepoint: Icons.skipNext
                icon.font.pixelSize: Theme.iconPx(22)
                onClicked: root.player.next()
            }

            IconButton {
                visible: root.player !== null && root.player.loopSupported
                implicitWidth: Theme.px(34)
                active: root.player !== null && root.player.loopState !== MprisLoopState.None
                codepoint: root.loopStateGlyph(root.player ? root.player.loopState : MprisLoopState.None)
                icon.color: active ? Theme.accent : Theme.textSurfaceVariant
                onClicked: root.player.loopState = root.nextLoopState(root.player.loopState)
            }
        }
    }

    // -- Background objects -------------------------------------------------
    // Mpris position isn't pushed live; poke it while visible and playing.
    Timer {
        running: root.open && root.player !== null && root.player.isPlaying
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.player.positionChanged()
    }
}

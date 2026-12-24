import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "Icons.js" as Icons

// Center bar media button: album art (or music/pause orb) + track title.
// Left: media panel; middle: play/pause; right: next track.
Button {
    id: mediaButton

    readonly property var player: ShellState.player

    visible: player !== null
    implicitWidth: mediaRow.implicitWidth + Theme.spacingM * 2
    implicitHeight: Theme.px(32)
    framed: true
    active: ShellState.panel === "media"
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            ShellState.toggle("media");
        else if (!player)
            return;
        else if (mouse.button === Qt.MiddleButton && player.canTogglePlaying)
            player.togglePlaying();
        else if (mouse.button === Qt.RightButton && player.canGoNext)
            player.next();
    }

    RowLayout {
        id: mediaRow
        anchors.centerIn: parent
        spacing: Theme.spacingS

        // Album art (a music note without art). Paused: art dimmed
        // under a centered pause glyph; playing: just the art.
        Item {
            id: mediaArt
            readonly property bool paused: !mediaButton.player || !mediaButton.player.isPlaying
            implicitWidth: Theme.px(24)
            implicitHeight: Theme.px(24)

            Fill {
                anchors.fill: parent
                visible: !albumArtClip.visible
                role: "orb"
                bordered: true

                MdIcon {
                    anchors.centerIn: parent
                    codepoint: mediaArt.paused ? Icons.pause : Icons.music
                    font.pixelSize: Theme.iconPx(14)
                }
            }

            ClippingRectangle {
                id: albumArtClip
                anchors.fill: parent
                visible: albumArtImage.status === Image.Ready
                radius: Theme.radiusSmall
                color: "transparent"
                border.width: 1
                border.color: Theme.borderLight

                Image {
                    id: albumArtImage
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 64
                    sourceSize.height: 64
                    source: mediaButton.player ? mediaButton.player.trackArtUrl : ""
                }

                Rectangle {
                    anchors.fill: parent
                    visible: mediaArt.paused
                    color: Theme.scrimStrong

                    MdIcon {
                        anchors.centerIn: parent
                        codepoint: Icons.pause
                        color: "#ffffff"
                        font.pixelSize: Theme.iconPx(14)
                    }
                }
            }
        }

        StyledText {
            Layout.maximumWidth: Theme.px(260)
            color: mediaArt.paused ? Theme.textSurfaceVariant : Theme.textSurface
            text: mediaButton.player ? (mediaButton.player.trackTitle || mediaButton.player.identity) : ""
        }
    }
}

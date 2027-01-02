import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import Quickshell.Widgets
import qs

// Center bar media button: album art (or music/pause orb) + track title (horizontal bar).
// Left: media panel; middle: play/pause; right: next track.
Button {
    id: mediaButton

    property var player: ShellState.player
    readonly property real maxTitleWidth: Theme.px(260)
    readonly property int horizontalPadding: Theme.spacingS + Theme.px(2)
    readonly property int artSize: Math.max(Theme.px(16), Math.min(Theme.px(24), Theme.barTrayHeight - Theme.px(8)))
    readonly property string titleText: ShellState.mediaTitle(player)

    visible: player !== null
    implicitWidth: Theme.barVertical
        ? Theme.barTrayHeight
        : (mediaArt.implicitWidth
            + (mediaTitle.visible ? mediaRow.spacing + Math.min(Math.ceil(mediaTitle.implicitWidth), maxTitleWidth) : 0)
            + horizontalPadding * 2)
    implicitHeight: Theme.barTrayHeight
    framed: true
    active: ShellState.panel === "media"
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
    Accessible.name: titleText || qsTr("Media")

    Controls.ToolTip.visible: Theme.barVertical && hovered && titleText !== ""
    Controls.ToolTip.delay: 500
    Controls.ToolTip.text: titleText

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
        anchors.fill: parent
        anchors.leftMargin: Theme.barVertical ? Math.max(0, Math.floor((Theme.barTrayHeight - mediaButton.artSize) / 2)) : mediaButton.horizontalPadding
        anchors.rightMargin: Theme.barVertical ? Math.max(0, Math.floor((Theme.barTrayHeight - mediaButton.artSize) / 2)) : mediaButton.horizontalPadding
        spacing: Theme.barVertical ? 0 : Theme.spacingS
        clip: true

        // Album art (a music note without art). Paused: art dimmed
        // under a centered pause glyph; playing: just the art.
        Item {
            id: mediaArt
            readonly property bool paused: !mediaButton.player || !mediaButton.player.isPlaying
            readonly property int glyphSize: Math.min(Theme.iconPx(14), Math.max(Theme.iconPx(10), Math.round(mediaButton.artSize * 0.6)))
            Layout.alignment: Qt.AlignCenter
            Layout.preferredWidth: mediaButton.artSize
            Layout.preferredHeight: mediaButton.artSize
            implicitWidth: mediaButton.artSize
            implicitHeight: mediaButton.artSize

            Fill {
                anchors.fill: parent
                visible: !albumArtClip.visible
                role: "orb"
                bordered: true

                MdIcon {
                    anchors.centerIn: parent
                    codepoint: mediaArt.paused ? Icons.pause : Icons.music
                    font.pixelSize: mediaArt.glyphSize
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
                        font.pixelSize: mediaArt.glyphSize
                    }
                }
            }
        }

        StyledText {
            id: mediaTitle
            visible: !Theme.barVertical && text !== ""
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.maximumWidth: mediaButton.maxTitleWidth
            Layout.alignment: Qt.AlignVCenter
            maximumLineCount: 1
            textFormat: Text.PlainText
            color: mediaArt.paused ? Theme.textSurfaceVariant : Theme.textSurface
            text: mediaButton.titleText
        }
    }
}

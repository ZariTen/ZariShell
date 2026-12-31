import QtQuick
import QtQuick.Layouts
import Quickshell
import qs

// Top-bar capture indicators for active microphone, audio monitor, camera, and screencast streams.
RowLayout {
    id: indicators
    objectName: "privacyIndicators"
    visible: mic.active || camera.active || screen.active || audio.active
    spacing: 0
    readonly property color trayColor: Qt.tint(Qt.tint(Theme.surface, Theme.bar), Theme.inset)

    component Badge: Item {
        id: badge
        required property string label
        required property var apps
        required property int glyph
        required property color tone
        property bool active: apps.length > 0
        visible: active
        implicitHeight: Theme.barTrayItemHeight
        implicitWidth: Math.max(Theme.px(20), icon.implicitWidth + Theme.spacingXs)
        Accessible.role: Accessible.StaticText
        Accessible.name: apps.length ? qsTr("%1: %2").arg(label).arg(apps.join(", ")) : label

        MdIcon {
            id: icon
            anchors.centerIn: parent
            codepoint: badge.glyph
            font.pixelSize: Math.min(Theme.iconPx(14), Theme.barIconSize)
            color: Theme.readableStatusText(badge.tone, indicators.trayColor)
        }

        HoverHandler { id: hover }
        PopupWindow {
            anchor.item: badge
            anchor.edges: Edges.Bottom
            anchor.gravity: Edges.Bottom
            anchor.margins.bottom: -Math.ceil((Theme.barHeight - badge.height) / 2) - Theme.spacingXs
            visible: badge.visible && hover.hovered
            implicitWidth: Math.min(Theme.px(340), Math.ceil(detail.implicitWidth) + Theme.spacingL * 2)
            implicitHeight: Math.ceil(detail.implicitHeight) + Theme.spacingM * 2
            color: "transparent"
            Rectangle {
                anchors.fill: parent
                radius: Theme.radius
                color: Theme.surface
                border.color: Theme.outlineVariant
                StyledText {
                    id: detail
                    anchors.centerIn: parent
                    width: parent.width - Theme.spacingL * 2
                    text: badge.Accessible.name
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                }
            }
        }
    }

    Badge {
        id: screen
        objectName: "screenCapture"
        label: qsTr("Screen capture active")
        apps: Privacy.apps.screen
        active: Privacy.directCasts > 0 || apps.length > 0
        tone: Theme.error
        glyph: Icons.monitorShare
    }
    Badge {
        id: camera
        objectName: "cameraCapture"
        label: qsTr("Camera in use")
        apps: Privacy.apps.camera
        tone: Theme.success
        glyph: Icons.camera
    }
    Badge {
        id: mic
        objectName: "micCapture"
        label: qsTr("Microphone in use")
        apps: Privacy.apps.mic
        tone: Theme.warning
        glyph: Icons.microphone
    }
    Badge {
        id: audio
        objectName: "audioCapture"
        label: qsTr("System audio capture active")
        apps: Privacy.apps.audio
        tone: Theme.warning
        glyph: Icons.waveform
    }

    Divider {
        Layout.leftMargin: Theme.spacingXs
        implicitHeight: Theme.px(14)
    }
}

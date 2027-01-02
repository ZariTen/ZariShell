import QtQuick
import QtQuick.Layouts
import Quickshell
import qs

// Bar capture indicators for active microphone, audio monitor, camera, and screencast streams.
GridLayout {
    id: indicators
    objectName: "privacyIndicators"
    Layout.alignment: Qt.AlignCenter
    visible: mic.active || camera.active || screen.active || audio.active
    columns: Theme.barVertical ? 1 : 999
    rowSpacing: 0
    columnSpacing: 0
    readonly property color trayColor: Qt.tint(Qt.tint(Theme.surface, Theme.bar), Theme.inset)

    component Badge: Item {
        id: badge
        required property string label
        required property var apps
        required property int glyph
        required property color tone
        property bool active: apps.length > 0
        Layout.alignment: Qt.AlignCenter
        visible: active
        implicitWidth: Theme.barVertical ? Theme.barTrayItemHeight : Math.max(Theme.px(20), icon.implicitWidth + Theme.spacingXs)
        implicitHeight: Theme.barVertical ? Math.max(Theme.px(20), icon.implicitHeight + Theme.spacingXs) : Theme.barTrayItemHeight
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
            readonly property int popupEdge: Theme.barPosition === "bottom" ? Edges.Top
                : Theme.barPosition === "left" ? Edges.Right
                : Theme.barPosition === "right" ? Edges.Left
                : Edges.Bottom
            readonly property int edgeOffset: -Math.ceil((Theme.barHeight - (Theme.barVertical ? badge.width : badge.height)) / 2) - Theme.spacingXs

            anchor.item: badge
            anchor.edges: popupEdge
            anchor.gravity: popupEdge
            anchor.margins.top: Theme.barPosition === "bottom" ? edgeOffset : 0
            anchor.margins.bottom: Theme.barPosition === "top" ? edgeOffset : 0
            anchor.margins.left: Theme.barPosition === "right" ? edgeOffset : 0
            anchor.margins.right: Theme.barPosition === "left" ? edgeOffset : 0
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
        Layout.alignment: Qt.AlignCenter
        Layout.leftMargin: Theme.barVertical ? 0 : Theme.spacingXs
        Layout.topMargin: Theme.barVertical ? Theme.spacingXs : 0
        implicitWidth: Theme.barVertical ? Theme.px(14) : 1
        implicitHeight: Theme.barVertical ? 1 : Theme.px(14)
    }
}

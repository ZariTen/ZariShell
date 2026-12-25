import QtQuick
import QtQuick.Layouts
import qs

// Shared notification body layout used by both Toasts and NotificationCenter.
RowLayout {
    id: content

    required property var notification
    property bool critical: false
    property real iconSize: Theme.px(40)
    property color appColor: critical ? Theme.error : Theme.accent
    property string timestamp: ""
    property real summarySize: Theme.fontBody
    property real bodySize: Theme.fontBody
    property int bodyMaxLines: 4
    property bool showActions: false

    spacing: Theme.spacingM

    NotifIcon {
        Layout.alignment: Qt.AlignTop
        implicitWidth: content.iconSize
        implicitHeight: content.iconSize
        notification: content.notification
        critical: content.critical
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Theme.px(2)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingS

            StyledText {
                Layout.fillWidth: true
                text: Notifs.appLabel(content.notification)
                font.pixelSize: Theme.fontSmall
                color: content.appColor
            }
            StyledText {
                visible: content.timestamp !== ""
                text: content.timestamp
                font.pixelSize: Theme.fontSmall
                color: Theme.outline
            }
            IconButton {
                implicitWidth: Theme.px(20)
                codepoint: Icons.close
                icon.font.pixelSize: Theme.iconPx(14)
                icon.color: Theme.textSurfaceVariant
                Accessible.name: qsTr("Dismiss notification")
                onClicked: Notifs.dismiss(content.notification)
            }
        }

        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            text: content.notification ? content.notification.summary : ""
            font.pixelSize: content.summarySize
            font.weight: Font.DemiBold
        }

        StyledText {
            Layout.fillWidth: true
            visible: text !== ""
            wrapMode: Text.WordWrap
            maximumLineCount: content.bodyMaxLines
            textFormat: Text.PlainText
            color: Theme.textSurfaceVariant
            font.pixelSize: content.bodySize
            text: content.notification ? content.notification.body : ""
        }

        Flow {
            Layout.fillWidth: true
            Layout.topMargin: Theme.spacingS
            visible: content.showActions && buttons.count > 0
            spacing: Theme.spacingS

            Repeater {
                id: buttons
                model: content.showActions ? Notifs.buttonActions(content.notification) : []
                delegate: ActionButton {
                    required property var modelData
                    text: modelData.text
                    implicitHeight: Theme.px(30)
                    onClicked: modelData.invoke()
                }
            }
        }
    }
}

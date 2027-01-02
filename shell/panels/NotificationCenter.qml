import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import qs

// Dropdown under the bar's bell: notification history, newest first.
Scope {
    id: root

    // -- State and derived properties ---------------------------------------
    readonly property bool open: ShellState.panel === "notifications"

    onOpenChanged: if (open) Notifs.markRead()
    Component.onCompleted: if (open) Notifs.markRead()

    // -- Visual tree --------------------------------------------------------
    DropPanel {
        id: panel
        name: "notifications"
        align: "right"
        cardWidth: Theme.widthPx(400)
        maxHeight: Math.max(Theme.px(200), panel.height - Theme.barInsetTop - Theme.barInsetBottom - Theme.gap * 5)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingM

            StyledText {
                Layout.fillWidth: true
                text: qsTr("Notifications")
                font.pixelSize: Theme.fontTitle + 2
                font.weight: Font.Bold
            }

            ActionButton {
                visible: Notifs.history.length > 0
                text: qsTr("Clear all")
                implicitHeight: Theme.px(30)
                onClicked: Notifs.clearAll()
            }
        }

        // Empty state
        Item {
            Layout.fillWidth: true
            implicitHeight: Theme.px(128)
            visible: Notifs.history.length === 0

            Column {
                anchors.centerIn: parent
                spacing: Theme.spacingS

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    implicitWidth: Theme.px(56)
                    implicitHeight: Theme.px(56)
                    radius: Theme.radiusFull
                    color: Theme.surfaceContainerHigh

                    MdIcon {
                        anchors.centerIn: parent
                        codepoint: Icons.bellOff
                        color: Theme.outline
                        font.pixelSize: Theme.iconPx(26)
                    }
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: qsTr("You're all caught up")
                    color: Theme.textSurfaceVariant
                }
            }
        }

        QsList {
            Layout.fillHeight: true
            Layout.preferredHeight: contentHeight
            visible: count > 0
            spacing: Theme.spacingS
            model: ScriptModel { values: Notifs.history }

            delegate: Rectangle {
                id: entry
                required property var modelData
                readonly property bool critical: modelData !== null && modelData.urgency === NotificationUrgency.Critical

                width: ListView.view.width
                implicitHeight: content.implicitHeight + Theme.spacingM * 2
                radius: Theme.radius
                color: critical ? Theme.criticalContainer : Theme.surfaceContainer
                border.width: 1
                border.color: Theme.outlineFaint

                HoverLayer {
                    radius: entry.radius
                    onClicked: {
                        var action = Notifs.clickAction(entry.modelData);
                        if (action)
                            action.invoke();
                    }
                }

                NotificationContent {
                    id: content
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.spacingM
                    notification: entry.modelData
                    critical: entry.critical
                    iconSize: Theme.px(36)
                    appColor: Theme.readableText(entry.color, entry.critical ? Theme.textPanelError : Theme.primaryIndicator, Theme.textSurface)
                    timestamp: Notifs.relativeTime(Notifs.timeOf(entry.modelData), ClockFormat.now)
                    bodySize: Theme.fontSmall + 1
                    bodyMaxLines: 3
                }
            }
        }
    }
}

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import qs

// Pop-up notification stack on the focused monitor with slide-in animation and expiry.
Scope {
    id: root

    // -- Derived state ------------------------------------------------------
    readonly property var live: Notifs.popups

    // -- Visual tree --------------------------------------------------------
    Variants {
        model: root.live.length > 0 && ShellState.panel !== "notifications" ? Quickshell.screens : []

        PanelWindow {
            required property var modelData
            readonly property bool showHere: root.live.length > 0
                && ShellState.panel !== "notifications"
                && ShellState.isFocusedScreen(modelData)

            screen: modelData
            visible: showHere
            color: "transparent"
            aboveWindows: true
            exclusionMode: ExclusionMode.Ignore
            mask: ShellState.modalInputGuard ? emptyMask : null
            readonly property Region emptyMask: Region {}

            anchors {
                top: true
                right: true
            }

            margins.top: Theme.barInsetTop + Theme.gap * 2
            margins.right: Theme.barPosition === "right" ? Theme.barSpace + Theme.gap * 2 : Theme.gap
            implicitWidth: Theme.widthPx(380)
            implicitHeight: Math.max(1, column.implicitHeight)

            WlrLayershell.namespace: "shell-notification"

            Column {
                id: column
                width: parent.width
                spacing: Theme.spacingS

                move: Transition {
                    NumberAnimation { properties: "y"; duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.emphasized }
                }

                Repeater {
                    model: ScriptModel { values: Notifs.popups }

                    delegate: Rectangle {
                        id: toast
                        required property var modelData
                        readonly property bool critical: modelData !== null && modelData.urgency === NotificationUrgency.Critical

                        width: column.width
                        implicitHeight: content.implicitHeight + Theme.spacingL * 2
                        radius: Theme.radiusLarge
                        color: "transparent"

                        Surface {
                            anchors.fill: parent
                            color: toast.critical ? Theme.panelError : Theme.panel
                            headerHeight: Theme.px(30)
                        }

                        // Slide in from the right.
                        transform: Translate { id: slide; x: 0 }
                        NumberAnimation on opacity { from: 0; to: 1; duration: Theme.durMedium }
                        Component.onCompleted: slideIn.start()
                        NumberAnimation {
                            id: slideIn
                            target: slide
                            property: "x"
                            from: 80
                            to: 0
                            duration: Theme.durLong
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.emphasized
                        }

                        MouseArea {
                            id: hoverArea
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: {
                                var action = Notifs.clickAction(toast.modelData);
                                if (action)
                                    action.invoke();
                                else
                                    Notifs.dismiss(toast.modelData);
                            }
                        }

                        NotificationContent {
                            id: content
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: Theme.spacingL
                            notification: toast.modelData
                            critical: toast.critical
                            summarySize: Theme.fontTitle - 1
                            showActions: true
                        }

                        // Popup expiry only hides the toast; it stays in the notification center.
                        PopupExpiry {
                            notification: toast.modelData
                            hovered: hoverArea.containsMouse
                            onExpired: Notifs.expirePopup(toast.modelData)
                        }
                    }
                }
            }
        }
    }
}

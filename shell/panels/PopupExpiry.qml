import QtQuick
import Quickshell.Services.Notifications
import qs

// Per-toast notification expiration timer honoring urgency, sender timeout, and hover pause.
Timer {
    id: expiry
    property var notification: null
    property bool hovered: false
    readonly property int timeout: !notification || notification.urgency === NotificationUrgency.Critical
        ? 0 : notification.expireTimeout >= 0 ? notification.expireTimeout : Settings.notificationTimeout
    signal expired()
    interval: Math.max(1, timeout)
    running: timeout > 0 && !hovered
    onTriggered: expired()
}

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import qs

// Notification server plus two views of it:
//  - popups:  what Toasts shows right now (expire after a few seconds)
//  - history: everything received, newest first, for the notification center
// Expiring a popup keeps the notification in history; dismissing or clearing
// from the center closes it for real.
Singleton {
    id: root

    // -- Public properties --------------------------------------------------
    property var popups: []
    property var history: []
    property int unread: 0
    property bool dnd: false   // Do Not Disturb: no toasts, history still kept
    property var times: ({})

    // -- Helper functions ---------------------------------------------------
    function timeOf(notification) {
        return (notification && times[notification.id]) || new Date();
    }

    // Turns an icon name, absolute path or file:// URL into an image source.
    function resolveIcon(iconName) {
        if (!iconName)
            return "";
        if (iconName.indexOf("/") === 0)
            return "file://" + iconName;
        var normalizedName = iconName;
        if (normalizedName.indexOf("image://icon/") === 0)
            normalizedName = normalizedName.substring(13);
        if (/^(file|image|qrc|https?):/.test(normalizedName))
            return normalizedName;
        return Quickshell.iconPath(normalizedName, true);
    }

    function isPath(iconName) {
        return !!iconName && (iconName.indexOf("/") === 0 || iconName.indexOf("file://") === 0);
    }

    // Desktop entry by desktop-entry hint, then by app name (id/name/startupClass).
    function entryFor(notification) {
        if (!notification)
            return null;
        var desktopId = notification.desktopEntry || "";
        if (desktopId !== "") {
            var directEntry = DesktopEntries.byId(desktopId) || DesktopEntries.heuristicLookup(desktopId);
            if (directEntry)
                return directEntry;
        }
        var appNameLower = (notification.appName || "").toLowerCase();
        if (appNameLower === "" || appNameLower === "notify-send")
            return null;
        var allEntries = DesktopEntries.applications.values;
        for (var i = 0; i < allEntries.length; i++) {
            var candidateEntry = allEntries[i];
            if ((candidateEntry.id || "").toLowerCase() === appNameLower
                || (candidateEntry.name || "").toLowerCase() === appNameLower
                || (candidateEntry.startupClass || "").toLowerCase() === appNameLower) {
                return candidateEntry;
            }
        }
        return DesktopEntries.heuristicLookup(notification.appName) || null;
    }

    // App icon: named appIcon, else the desktop entry's icon.
    function appIconFor(notification) {
        if (!notification)
            return "";
        var namedIcon = isPath(notification.appIcon) ? "" : resolveIcon(notification.appIcon);
        if (namedIcon !== "")
            return namedIcon;
        var desktopEntry = entryFor(notification);
        return desktopEntry && desktopEntry.icon ? resolveIcon(desktopEntry.icon) : "";
    }

    // Large picture: notification image, else an appIcon given as a file path.
    function imageFor(notification) {
        if (!notification)
            return "";
        if (notification.image)
            return resolveIcon(notification.image);
        return isPath(notification.appIcon) ? resolveIcon(notification.appIcon) : "";
    }

    function appLabel(notification) {
        return NotifLogic.appLabel(notification, text => qsTr(text));
    }

    function buttonActions(notification) {
        return NotifLogic.buttonActions(notification);
    }

    function clickAction(notification) {
        return NotifLogic.clickAction(notification);
    }

    function without(list, targetNotification) {
        return list.filter(item => item !== targetNotification);
    }

    function expirePopup(notification) {
        popups = without(popups, notification);
    }

    function dismiss(notification) {
        if (!notification)
            return;
        popups = without(popups, notification);
        history = without(history, notification);
        notification.dismiss();
    }

    function clearAll() {
        var previousHistory = history.slice();
        popups = [];
        history = [];
        times = {};
        unread = 0;
        for (var i = 0; i < previousHistory.length; i++)
            previousHistory[i].dismiss();
    }

    function markRead() {
        unread = 0;
    }

    function relativeTime(timestamp, now) {
        return NotifLogic.relativeTime(timestamp, now, ClockFormat.date, ClockFormat.time, text => qsTr(text));
    }

    Connections {
        target: Settings
        function onNotificationHistoryLimitChanged() { root.history = NotifLogic.applyHistoryCap(root.history, Settings.notificationHistoryLimit); }
        function onNotificationPopupLimitChanged() { root.popups = NotifLogic.applyPopupCap(root.popups, Settings.notificationPopupLimit); }
    }

    // -- Background objects -------------------------------------------------
    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: notification => {
            notification.tracked = true;
            root.times[notification.id] = new Date();
            // Sender closed it (or we dismissed it): drop it everywhere.
            notification.closed.connect(() => {
                root.popups = root.without(root.popups, notification);
                root.history = root.without(root.history, notification);
                delete root.times[notification.id];
            });
            var next = NotifLogic.appendNotification(
                root.history,
                root.popups,
                notification,
                Settings.notificationHistoryLimit,
                Settings.notificationPopupLimit,
                root.dnd,
                notification.urgency === NotificationUrgency.Critical
            );
            root.history = next.history;
            root.popups = next.popups;
            if (ShellState.panel !== "notifications")
                root.unread++;
        }
    }
}

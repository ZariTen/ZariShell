.pragma library

// Pure notification formatting, action filtering, and list-capping logic.

function appLabel(notification, tr) {
    var translate = tr || (text => text);
    var rawAppName = (notification && notification.appName) || "";
    if (rawAppName === "" || rawAppName === "notify-send")
        return translate("System");
    return rawAppName;
}

// Actions that get a button. The spec's "default" action is invoked by
// clicking the notification itself, and an empty label would be a blank button.
function buttonActions(notification) {
    if (!notification || !notification.actions)
        return [];
    return notification.actions.filter(action => action.identifier !== "default" && action.text.trim() !== "");
}

// What clicking the notification invokes: its "default" action, else the first one.
function clickAction(notification) {
    var actions = notification && notification.actions ? notification.actions : [];
    return actions.find(action => action.identifier === "default") ?? actions[0] ?? null;
}

function relativeTime(timestamp, now, formatDate, formatTime, tr) {
    var translate = tr || (text => text);
    var elapsedSeconds = Math.max(0, Math.floor((now - timestamp) / 1000));
    if (elapsedSeconds < 60)
        return translate("now");
    if (elapsedSeconds < 3600)
        return translate("%1m ago").arg(Math.floor(elapsedSeconds / 60));
    if (elapsedSeconds < 86400)
        return translate("%1h ago").arg(Math.floor(elapsedSeconds / 3600));
    return translate("%1 %2").arg(formatDate(timestamp, false)).arg(formatTime(timestamp));
}

function applyHistoryCap(history, limit) {
    return history.slice(0, limit);
}

function applyPopupCap(popups, limit) {
    return popups.slice(Math.max(0, popups.length - limit));
}

function appendNotification(history, popups, notification, historyLimit, popupLimit, dnd, isCritical) {
    var nextHistory = applyHistoryCap([notification].concat(history), historyLimit);
    var nextPopups = popups;
    if (!dnd || isCritical)
        nextPopups = applyPopupCap(popups.concat([notification]), popupLimit);
    return { history: nextHistory, popups: nextPopups };
}

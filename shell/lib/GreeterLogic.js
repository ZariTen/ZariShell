.pragma library

// Pure monitor selection, default user/session picking, and desktop session
// parsing for the greetd greeter.

function isInternal(screen) {
    return /^(eDP|LVDS|DSI)/i.test(screen.name || "");
}

function pickMain(screenList, configuredMonitor) {
    if (screenList.length === 0)
        return null;
    if (configuredMonitor !== "") {
        for (var i = 0; i < screenList.length; i++) {
            if (screenList[i].name === configuredMonitor)
                return screenList[i];
        }
    }
    var sortedScreens = screenList.slice();
    sortedScreens.sort(function (firstScreen, secondScreen) {
        var firstIsInternal = isInternal(firstScreen) ? 1 : 0;
        var secondIsInternal = isInternal(secondScreen) ? 1 : 0;
        if (firstIsInternal !== secondIsInternal)
            return firstIsInternal - secondIsInternal; // external first
        var firstPixels = firstScreen.width * firstScreen.height * firstScreen.devicePixelRatio * firstScreen.devicePixelRatio;
        var secondPixels = secondScreen.width * secondScreen.height * secondScreen.devicePixelRatio * secondScreen.devicePixelRatio;
        if (firstPixels !== secondPixels)
            return secondPixels - firstPixels;         // most physical pixels
        var firstAtOrigin = (firstScreen.x === 0 && firstScreen.y === 0) ? 0 : 1;
        var secondAtOrigin = (secondScreen.x === 0 && secondScreen.y === 0) ? 0 : 1;
        if (firstAtOrigin !== secondAtOrigin)
            return firstAtOrigin - secondAtOrigin;     // at 0,0
        return (firstScreen.x - secondScreen.x) || (firstScreen.y - secondScreen.y); // leftmost
    });
    return sortedScreens[0];
}

function pickDefaultUser(currentUserName, savedUser, users) {
    if (currentUserName !== "")
        return currentUserName;
    if (savedUser !== "" && (users.length === 0 || users.some(userEntry => userEntry.name === savedUser)))
        return savedUser;
    if (users.length > 0)
        return users[0].name;
    return "";
}

function pickDefaultSession(sessions, savedSession, defaultCommand, defaultName) {
    if (sessions.length === 0)
        return -1;
    var matchedIndex = savedSession !== "" ? sessions.findIndex(sessionEntry => sessionEntry.name === savedSession) : -1;
    if (matchedIndex < 0 && defaultCommand) {
        matchedIndex = sessions.findIndex(sessionEntry => sessionEntry.exec[0] === defaultCommand
            || sessionEntry.exec[0].endsWith("/" + defaultCommand));
    }
    if (matchedIndex < 0)
        matchedIndex = sessions.findIndex(sessionEntry => sessionEntry.name === defaultName);
    return matchedIndex; // -1 keeps the GreeterConfig fallback
}

function parseSessions(text, commandHelper) {
    var entriesByFile = {};
    var fileOrder = [];
    text.split("\n").forEach(function (line) {
        var tabIndex = line.indexOf("\t");
        if (tabIndex < 0)
            return;
        var filePath = line.slice(0, tabIndex);
        var keyValue = line.slice(tabIndex + 1);
        var equalIndex = keyValue.indexOf("=");
        var key = keyValue.slice(0, equalIndex);
        var value = keyValue.slice(equalIndex + 1);
        if (!entriesByFile[filePath]) {
            entriesByFile[filePath] = {};
            fileOrder.push(filePath);
        }
        if (entriesByFile[filePath][key] === undefined)
            entriesByFile[filePath][key] = value; // first (unlocalized) key wins
    });
    var parsedSessions = [];
    fileOrder.forEach(function (filePath) {
        var desktopEntry = entriesByFile[filePath];
        if (!desktopEntry.Exec || desktopEntry.NoDisplay === "true" || desktopEntry.Hidden === "true")
            return;
        var entryName = commandHelper.decodeString(desktopEntry.Name || "");
        var entryIcon = commandHelper.decodeString(desktopEntry.Icon || "");
        if (entryName === null || entryIcon === null)
            return;
        entryName = entryName || filePath.split("/").pop();
        var commandArgs = commandHelper.parse(desktopEntry.Exec, true, {
            name: entryName,
            path: filePath,
            icon: entryIcon
        });
        if (commandArgs.length === 0)
            return;
        parsedSessions.push({
            name: entryName,
            exec: commandArgs
        });
    });
    return parsedSessions;
}

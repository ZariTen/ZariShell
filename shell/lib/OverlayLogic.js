.pragma library

// Pure filtering, item building, and launch-spec logic for the overlay
// (application launcher, clipboard history, and window switcher).

function filterApps(allApps, query, rankCounts) {
    var needle = query.toLowerCase();
    var prefixMatches = [];
    var otherMatches = [];
    for (var i = 0; i < allApps.length; i++) {
        var app = allApps[i];
        var appName = app.name.toLowerCase();
        if (needle === "")
            otherMatches.push(app);
        else if (appName.indexOf(needle) === 0)
            prefixMatches.push(app);
        else if (appName.indexOf(needle) !== -1
            || (app.genericName || "").toLowerCase().indexOf(needle) !== -1
            || app.keywords.join(" ").toLowerCase().indexOf(needle) !== -1)
            otherMatches.push(app);
    }
    var compareApps = (firstApp, secondApp) =>
        (rankCounts[secondApp.id] || 0) - (rankCounts[firstApp.id] || 0)
        || firstApp.name.localeCompare(secondApp.name);
    prefixMatches.sort(compareApps);
    otherMatches.sort(compareApps);
    return prefixMatches.concat(otherMatches).slice(0, 60);
}

function filterWindows(allToplevels, query) {
    var matchingWindows = [];
    var needle = query.toLowerCase();
    for (var i = 0; i < allToplevels.length; i++) {
        var title = allToplevels[i].title.toLowerCase();
        if (needle === "" || title.indexOf(needle) !== -1)
            matchingWindows.push(allToplevels[i]);
    }
    return matchingWindows;
}

function filterClipboard(clipPreviews, query) {
    var matchingIndices = [];
    var needle = query.toLowerCase();
    for (var i = 0; i < clipPreviews.length && matchingIndices.length < 40; i++) {
        if (needle === "" || clipPreviews[i].toLowerCase().indexOf(needle) !== -1)
            matchingIndices.push(i);
    }
    return matchingIndices;
}

function itemCount(mode, appsCount, clipHitsCount, windowsCount, calcResult) {
    if (mode === "launcher")
        return appsCount + (calcResult !== "" ? 1 : 0);
    if (mode === "clipboard")
        return clipHitsCount;
    return windowsCount;
}

// { title, subtitle, icon (theme icon name or ""), glyph (codepoint) }
function buildItem(mode, index, state) {
    var icons = state.icons;
    var tr = state.tr || (text => text);
    if (mode === "launcher") {
        if (state.calcResult !== "" && index === 0)
            return { title: state.calcResult, subtitle: tr("Press Enter to copy result"), icon: "", glyph: icons.calculator };
        var app = state.apps[index - (state.calcResult !== "" ? 1 : 0)];
        return {
            title: app.name,
            subtitle: app.comment || app.genericName || "",
            icon: app.icon,
            glyph: icons.apps
        };
    }
    if (mode === "clipboard") {
        var previewText = state.clipPreviews[state.clipHits[index]].replace(/\s+/g, " ");
        var isBinaryImage = /^\[\[ binary data/.test(previewText);
        return {
            title: previewText,
            subtitle: "",
            icon: "",
            glyph: isBinaryImage ? icons.image : icons.clipboard
        };
    }
    var windowItem = state.windows[index];
    var appId = windowItem.wayland ? windowItem.wayland.appId : "";
    var desktopEntry = appId !== "" && state.lookupDesktopEntry ? state.lookupDesktopEntry(appId) : null;
    var workspaceSuffix = windowItem.workspace ? tr("  \u00b7  workspace %1").arg(windowItem.workspace.name) : "";
    return {
        title: windowItem.title,
        subtitle: (desktopEntry ? desktopEntry.name : appId) + workspaceSuffix,
        icon: desktopEntry ? desktopEntry.icon : appId,
        glyph: icons.application
    };
}

// Keep app lifetimes separate from quickshell.service when supported.
function buildLaunchSpec(app, shellDir, useSystemdScope) {
    if (app.runInTerminal || !app.command || app.command.length === 0)
        return null;
    var command;
    if (useSystemdScope === "false")
        command = app.command.slice();
    else if (useSystemdScope === "true")
        command = ["systemd-run", "--user", "--scope", "--collect", "--quiet", "--"].concat(app.command);
    else
        command = ["sh", shellDir + "/scripts/launch-app.sh", useSystemdScope].concat(app.command);
    return {
        command: command,
        workingDirectory: app.workingDirectory || ""
    };
}

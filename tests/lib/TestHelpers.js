.pragma library

// Shared assertion and QML item-tree lookup helpers for QML regression tests.

function check(condition, message) {
    if (!condition)
        throw new Error(message);
}

function find(item, predicate) {
    if (!item)
        return null;
    if (predicate(item))
        return item;
    if (item.contentItem) {
        var inWindow = find(item.contentItem, predicate);
        if (inWindow)
            return inWindow;
    }
    var kids = item.children || item.data || [];
    for (var i = 0; i < kids.length; i++) {
        var found = find(kids[i], predicate);
        if (found)
            return found;
    }
    return null;
}

function findByName(item, name) {
    return find(item, node => node.objectName === name);
}

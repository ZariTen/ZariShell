const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const shellDir = path.join(__dirname, '..', 'shell');
const qmlFiles = fs.readdirSync(shellDir).filter(file => file.endsWith('.qml'));

// Every interactive layer-shell panel using Exclusive keyboard focus must drop
// its input mask immediately when closing so Hyprland's refocusLastWindow()
// does not hit the fading surface and jump back to the previous workspace.
const interactivePanels = [];
for (const file of qmlFiles) {
    const source = fs.readFileSync(path.join(shellDir, file), 'utf8');
    if (!/WlrLayershell\.keyboardFocus\s*:/.test(source))
        continue;
    interactivePanels.push(file);
    assert.match(
        source,
        /mask\s*:\s*[^?\n]+\?\s*null\s*:\s*emptyMask/,
        `${file} must drop its input mask to emptyMask while closing`
    );
    assert.match(
        source,
        /readonly property Region emptyMask:\s*Region\s*\{\s*\}/,
        `${file} must define an emptyMask Region`
    );
}

const expectedKeyboardLayers = ['ModalLayer.qml'];
assert.deepEqual(interactivePanels.sort(), expectedKeyboardLayers);

// Every interactive modal panel must go through ModalLayer (directly or via DropPanel).
for (const file of ['AuthDialog.qml', 'DropPanel.qml', 'Overlay.qml', 'SettingsPanel.qml', 'WallpaperPicker.qml']) {
    const source = fs.readFileSync(path.join(shellDir, file), 'utf8');
    assert.match(source, /\bModalLayer\s*\{/, `${file} must use ModalLayer for focus-release masking`);
}
for (const file of ['MediaPanel.qml', 'NotificationCenter.qml']) {
    const source = fs.readFileSync(path.join(shellDir, file), 'utf8');
    assert.match(source, /\bDropPanel\s*\{/, `${file} must use DropPanel (backed by ModalLayer)`);
}

const barSource = fs.readFileSync(path.join(shellDir, 'Bar.qml'), 'utf8');
assert.match(
    barSource,
    /mask:\s*Region\s*\{\s*item:\s*ShellState\.modalInputGuard\s*\?\s*null\s*:\s*band\s*\}/,
    'Bar.qml must suppress its input mask while ShellState.modalInputGuard is active'
);

const toastsSource = fs.readFileSync(path.join(shellDir, 'Toasts.qml'), 'utf8');
assert.match(
    toastsSource,
    /mask:\s*ShellState\.modalInputGuard\s*\?\s*emptyMask\s*:\s*null/,
    'Toasts.qml must suppress its input mask while ShellState.modalInputGuard is active'
);

const authSource = fs.readFileSync(path.join(shellDir, 'AuthDialog.qml'), 'utf8');
assert.match(
    authSource,
    /property:\s*"polkitActive"/,
    'AuthDialog.qml must report its active state to ShellState.polkitActive'
);

console.log(`PASS panel focus release coverage across ${interactivePanels.length} interactive panels, Bar, and Toasts`);

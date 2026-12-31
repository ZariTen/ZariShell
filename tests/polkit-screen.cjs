const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync(__dirname + '/../shell/panels/AuthDialog.qml', 'utf8');
assert.match(source, /\bLazyLoader\s*\{[\s\S]*?\bModalLayer\s*\{/, 'AuthDialog must lazy-load its ModalLayer');
assert.match(source, /onActiveChanged:\s*\{\s*if\s*\(active\)\s*activatePrompt\(\);/, 'onActiveChanged must call activatePrompt when activated');
assert.match(source, /Component\.onCompleted:\s*\{\s*if\s*\(active\)\s*activatePrompt\(\);/, 'Component.onCompleted must call activatePrompt on cold mount');
const handler = source.match(/function activatePrompt\(\) \{([\s\S]*?)^            \}/m)[1];
const first = {name: 'first'}, focused = {name: 'focused'};
let current = focused, focusCalls = 0;
const context = vm.createContext({
    active: true,
    screen: first,
    ShellState: {focusedScreen: () => current},
    secret: {forceActiveFocus: () => {
        assert.equal(context.screen, current, 'Select output before focusing the prompt');
        focusCalls++;
    }}
});
vm.runInContext(handler, context);
assert.equal(context.screen, focused, 'Activation must choose the focused output, not screens[0]');
current = first;
vm.runInContext(handler, context);
assert.equal(context.screen, first, 'Next activation must sample the new focused output');
assert.equal(focusCalls, 2);
console.log('PASS polkit lazy-load and activation screen selection using fake focus only');

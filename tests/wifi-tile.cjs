const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

const source = fs.readFileSync(__dirname + '/../shell/QuickSettings.qml', 'utf8');
const context = vm.createContext({
    qsTr: text => text,
    ShellState: {wifiGlyph: signal => 0xF0900 + Math.round(signal * 100)},
    wifi: {radioOn: true, activeSsid: '', activeSignal: 0, wired: '', connecting: ''}
});
vm.runInContext('String.prototype.arg = function(value) { return this.replace(/%1/g, value); };', context);
for (const name of ['wifiTileIcon', 'wifiTileSublabel']) {
    const match = source.match(new RegExp('^    function ' + name + '\\([^\\n]*\\) \\{[\\s\\S]*?^    \\}', 'm'));
    assert(match, name + ' must be a production helper in QuickSettings.qml');
    vm.runInContext(match[0], context);
}

function tile(state) {
    Object.assign(context.wifi, {radioOn: true, activeSsid: '', activeSignal: 0, wired: '', connecting: ''}, state);
    return {icon: context.wifiTileIcon(), sublabel: context.wifiTileSublabel()};
}

assert.deepEqual(tile({wired: 'Wired connection 1'}), {
    icon: 0xF0200,
    sublabel: 'Via Ethernet'
}, 'An ethernet connection must use the ethernet symbol and say it is connected via ethernet');
assert.deepEqual(tile({radioOn: false, wired: 'Wired connection 1'}), {
    icon: 0xF0200,
    sublabel: 'Off \u00b7 Ethernet'
}, 'Wi-Fi off with ethernet still identifies the active wired connection');
assert.deepEqual(tile({activeSsid: 'Home', activeSignal: 80, wired: 'Wired connection 1'}), {
    icon: 0xF0900 + 80,
    sublabel: 'Home'
}, 'A connected Wi-Fi network takes precedence over ethernet');
assert.deepEqual(tile({}), {icon: 0xF05A9, sublabel: 'Not connected'});
assert.deepEqual(tile({radioOn: false}), {icon: 0xF05AA, sublabel: 'Off'});
assert.deepEqual(tile({connecting: 'Cafe'}), {icon: 0xF05A9, sublabel: 'Connecting to Cafe\u2026'});
console.log('PASS Wi-Fi tile shows ethernet symbol and explicit wired status');

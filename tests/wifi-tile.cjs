const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

const icons = vm.createContext({});
vm.runInContext(fs.readFileSync(__dirname + '/../shell/Icons.js', 'utf8').replace(/^\.pragma library\s*/m, ''), icons);
const source = fs.readFileSync(__dirname + '/../shell/QuickSettings.qml', 'utf8');
const context = vm.createContext({
    Icons: icons,
    qsTr: text => text,
    ShellState: {wifiGlyph: signal => 0xF0900 + Math.round(signal * 100)},
    wifi: {radioOn: true, activeSsid: '', activeSignal: 0, wired: '', connecting: ''}
});
vm.runInContext('String.prototype.arg = function(value) { return this.replace(/%1/g, value); };', context);
for (const name of ['wifiTileShowsEthernet', 'wifiTileIcon', 'wifiTileLabel', 'wifiTileSublabel']) {
    const match = source.match(new RegExp('^    function ' + name + '\\([^\\n]*\\) \\{[\\s\\S]*?^    \\}', 'm'));
    assert(match, name + ' must be a production helper in QuickSettings.qml');
    vm.runInContext(match[0], context);
}

function tile(state) {
    Object.assign(context.wifi, {radioOn: true, activeSsid: '', activeSignal: 0, wired: '', connecting: ''}, state);
    return {
        icon: context.wifiTileIcon(),
        label: context.wifiTileLabel(),
        sublabel: context.wifiTileSublabel()
    };
}

assert.deepEqual(tile({wired: 'Wired connection 1'}), {
    icon: 0xF0200,
    label: 'Ethernet',
    sublabel: 'Connected'
}, 'An ethernet connection replaces the Wi-Fi tile with Ethernet Connected');
assert.deepEqual(tile({radioOn: false, wired: 'Wired connection 1'}), {
    icon: 0xF0200,
    label: 'Ethernet',
    sublabel: 'Connected'
}, 'Ethernet Connected remains visible when the Wi-Fi radio is off');
assert.deepEqual(tile({activeSsid: 'Home', activeSignal: 80, wired: 'Wired connection 1'}), {
    icon: 0xF0900 + 80,
    label: 'Wi-Fi',
    sublabel: 'Home'
}, 'A connected Wi-Fi network takes precedence over ethernet');
assert.deepEqual(tile({}), {icon: 0xF05A9, label: 'Wi-Fi', sublabel: 'Not connected'});
assert.deepEqual(tile({radioOn: false}), {icon: 0xF05AA, label: 'Wi-Fi', sublabel: 'Off'});
assert.deepEqual(tile({connecting: 'Cafe'}), {icon: 0xF05A9, label: 'Wi-Fi', sublabel: 'Connecting to Cafe\u2026'});
console.log('PASS Wi-Fi tile becomes Ethernet Connected when wired');

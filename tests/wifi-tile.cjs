const assert = require('node:assert/strict');
const { loadJs } = require('./lib/load-js.cjs');

const Icons = loadJs('shell/lib/Icons.js');
const WifiLogic = loadJs('shell/lib/WifiLogic.js');
const wifiGlyph = signal => 0xF0900 + Math.round(signal * 100);
const tr = text => text;

function tile(overrides) {
    const wifi = { radioOn: true, activeSsid: '', activeSignal: 0, wired: '', connecting: '', ...overrides };
    return {
        icon: WifiLogic.tileIcon(wifi, Icons, wifiGlyph),
        label: WifiLogic.tileLabel(wifi, tr),
        sublabel: WifiLogic.tileSublabel(wifi, tr)
    };
}

assert.deepEqual(tile({ wired: 'Wired connection 1' }), {
    icon: Icons.ethernet,
    label: 'Ethernet',
    sublabel: 'Connected'
}, 'An ethernet connection replaces the Wi-Fi tile with Ethernet Connected');
assert.deepEqual(tile({ radioOn: false, wired: 'Wired connection 1' }), {
    icon: Icons.ethernet,
    label: 'Ethernet',
    sublabel: 'Connected'
}, 'Ethernet Connected remains visible when the Wi-Fi radio is off');
assert.deepEqual(tile({ activeSsid: 'Home', activeSignal: 80, wired: 'Wired connection 1' }), {
    icon: 0xF0900 + 80,
    label: 'Wi-Fi',
    sublabel: 'Home'
}, 'A connected Wi-Fi network takes precedence over ethernet');
assert.deepEqual(tile({}), { icon: Icons.wifi, label: 'Wi-Fi', sublabel: 'Not connected' });
assert.deepEqual(tile({ radioOn: false }), { icon: Icons.wifiOff, label: 'Wi-Fi', sublabel: 'Off' });
assert.deepEqual(tile({ connecting: 'Cafe' }), { icon: Icons.wifi, label: 'Wi-Fi', sublabel: 'Connecting to Cafe\u2026' });
console.log('PASS Wi-Fi tile becomes Ethernet Connected when wired');

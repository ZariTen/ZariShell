const assert = require('node:assert/strict');
const { loadJs } = require('./lib/load-js.cjs');

const Icons = loadJs('shell/lib/Icons.js');
const OverlayLogic = loadJs('shell/lib/OverlayLogic.js');

const app = { name: 'Example', comment: '', icon: '' };
const state = {
    apps: [app],
    clipPreviews: [],
    clipHits: [],
    windows: [],
    calcResult: '4',
    icons: Icons,
    tr: text => text
};

assert.equal(OverlayLogic.itemCount('launcher', 1, 0, 0, '4'), 2, 'Calculator result must precede app matches');
assert.equal(OverlayLogic.buildItem('launcher', 0, state).title, '4');
assert.equal(OverlayLogic.buildItem('launcher', 0, state).glyph, Icons.calculator);
assert.equal(OverlayLogic.buildItem('launcher', 1, state).title, 'Example');

state.calcResult = '';
assert.equal(OverlayLogic.itemCount('launcher', 1, 0, 0, ''), 1);
assert.equal(OverlayLogic.buildItem('launcher', 0, state).title, 'Example');
assert.equal(OverlayLogic.buildItem('launcher', 0, state).glyph, Icons.apps);
console.log('PASS calculator result, item building, and application offsets');

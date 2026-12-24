const assert = require('node:assert/strict');
const { loadJs } = require('./lib/load-js.cjs');

const NotifLogic = loadJs('shell/lib/NotifLogic.js');

let history = [];
let popups = [];
for (let id = 0; id < 4; id++) {
    const next = NotifLogic.appendNotification(history, popups, { id, urgency: 1 }, 2, 1, false, false);
    history = next.history;
    popups = next.popups;
}
assert.equal(history.length, 2, 'History must honor configured cap');
assert.equal(popups.length, 1, 'Popups must honor configured cap');

const zeroCap = NotifLogic.appendNotification(history, popups, { id: 5, urgency: 2 }, 2, 0, false, true);
assert.equal(zeroCap.popups.length, 0, 'Zero popup cap must disable popups, including critical');
console.log('PASS notification caps using NotifLogic and fake notification objects');

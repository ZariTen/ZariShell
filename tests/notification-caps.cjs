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

assert.equal(NotifLogic.appLabel(null), 'System', 'Null notification must fall back to System label');
assert.deepEqual(NotifLogic.buttonActions(null), [], 'Null notification must return no action buttons');
assert.equal(NotifLogic.clickAction(null), null, 'Null notification must return no click action');
console.log('PASS notification caps and null guards using NotifLogic');

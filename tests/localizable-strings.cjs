const assert = require('node:assert/strict');
const { loadJs } = require('./lib/load-js.cjs');

const NotifLogic = loadJs('shell/lib/NotifLogic.js');
const messages = [];
const tr = text => {
    messages.push(text);
    return 'translated ' + text;
};

assert.equal(
    NotifLogic.relativeTime(0, 300000, () => 'date', () => 'time', tr),
    'translated 5m ago',
    'Dynamic count must be substituted into an extractable message'
);
assert(messages.includes('%1m ago'), 'Translator must receive the whole message, not an English suffix');
assert.equal(NotifLogic.appLabel({ appName: 'User-provided app name' }, tr), 'User-provided app name', 'Never translate application content');
assert.equal(NotifLogic.appLabel({ appName: '' }, tr), 'translated System');
console.log('PASS translation-ready messages, placeholders, and untouched application names');

const fs = require('node:fs');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const assert = require('node:assert/strict');
const { loadJs } = require('./lib/load-js.cjs');

const OverlayLogic = loadJs('shell/lib/OverlayLogic.js');
const manyPreviews = Array.from({ length: 999 }, (_, index) => `entry-${index + 1}`);
assert.equal(OverlayLogic.filterClipboard(manyPreviews, '').length, 999, 'Clipboard overlay filter must not truncate entries below 999');
assert.equal(OverlayLogic.filterClipboard(manyPreviews, 'entry-999').length, 1, 'Clipboard overlay search must find entry 999');

const work = fs.mkdtempSync(path.join(process.env.TMPDIR, 'zs-clip-limit.'));
const bin = path.join(work, 'bin');
fs.mkdirSync(bin);
const trace = path.join(work, 'trace');

fs.writeFileSync(
    path.join(bin, 'wl-paste'),
    `#!/bin/sh\nprintf '%s\\n' "wl-paste $*" >> "$ZS_TEST_TRACE"\nexec /run/current-system/sw/bin/sleep 5\n`,
    { mode: 0o755 }
);
fs.writeFileSync(
    path.join(bin, 'cliphist'),
    `#!/bin/sh\nprintf '%s\\n' "cliphist $*" >> "$ZS_TEST_TRACE"\n[ "$1" = list ] || exit 90\ni=1\nwhile [ "$i" -le 120 ]; do\n  printf '%s\\titem-%s\\n' "$i" "$i"\n  i=$((i + 1))\ndone\n`,
    { mode: 0o755 }
);

const result = spawnSync('bash', ['tests/run-qml-regression.sh', 'clipboard-limit.qml'], {
    cwd: path.resolve(__dirname, '..'),
    encoding: 'utf8',
    env: {
        ...process.env,
        PATH: `${bin}:${process.env.PATH}`,
        ZS_TEST_TRACE: trace,
        DBUS_SESSION_BUS_ADDRESS: 'unix:path=/nonexistent/zs-test',
        DBUS_SYSTEM_BUS_ADDRESS: 'unix:path=/nonexistent/zs-test'
    }
});
console.log(`Retained clipboard limit scratch: ${work}\n${result.stdout}${result.stderr}`);
assert.equal(result.status, 0, 'Real QML clipboard limit regression');

const calls = fs.readFileSync(trace, 'utf8').trim().split('\n');
const watcherCalls = calls.filter(line => line.startsWith('wl-paste '));
assert.deepEqual(watcherCalls, [
    'wl-paste --watch cliphist -max-items 80 store',
    'wl-paste --watch cliphist -max-items 250 store',
    'wl-paste --watch cliphist -max-items 15 store',
    'wl-paste --watch cliphist -max-items 999 store'
], 'Watcher must pass -max-items and restart only with settled enabled limits');
assert.equal(calls.filter(line => line === 'cliphist list').length, 2, 'Only explicit refreshes may query history');
console.log('PASS clipboard max size watcher restart, list capping, and overlay filtering');

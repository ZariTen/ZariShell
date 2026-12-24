const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const { loadJs, repoRoot } = require('./lib/load-js.cjs');

const SysStatsLogic = loadJs('shell/lib/SysStatsLogic.js');
const work = fs.mkdtempSync(path.join(process.env.TMPDIR, 'zs-disks.'));
console.log('Retained disk scratch:', work);
const scriptPath = path.join(work, 'sysstats.sh');
fs.copyFileSync(path.join(repoRoot, 'shell/scripts/sysstats.sh'), scriptPath);
fs.writeFileSync(path.join(work, 'cat'), '#!/bin/sh\nexit 1\n', { mode: 0o700 });
fs.writeFileSync(path.join(work, 'df'), `#!${process.execPath}\nconst fs=require('node:fs');fs.writeFileSync(process.env.ZS_TRACE,JSON.stringify(process.argv.slice(2)));console.log('Mounted on Size Used\\n/ 100 20\\n/custom home 200 30\\n/mount;$literal 300 40');`, { mode: 0o700 });
const tail = spawnSync('/bin/sh', ['-c', 'command -v tail'], { encoding: 'utf8' }).stdout.trim();
fs.symlinkSync(tail, path.join(work, 'tail'));

const args = Array.from(SysStatsLogic.extraStatsCommand(scriptPath, ['/', '/custom home', '/mount;$literal']));
const result = spawnSync('/bin/sh', args.slice(1), {
    encoding: 'utf8',
    env: { PATH: work, HOME: '/custom home', XDG_CONFIG_HOME: work, ZS_TRACE: path.join(work, 'trace'), DBUS_SESSION_BUS_ADDRESS: 'unix:path=/nonexistent/zs-test', DBUS_SYSTEM_BUS_ADDRESS: 'unix:path=/nonexistent/zs-test' }
});
assert.equal(result.status, 0, result.stderr);
assert.deepEqual(
    JSON.parse(fs.readFileSync(path.join(work, 'trace'), 'utf8')),
    ['-B1', '--output=target,size,used', '--', '/', '/custom home', '/mount;$literal'],
    'Disk paths must remain separate argv operands'
);
const parsed = SysStatsLogic.parseExtraStats(result.stdout + 'bad malformed line\n/duplicate 100 bad\n/ 100 20\n');
assert.deepEqual(
    JSON.parse(JSON.stringify(parsed.disks)),
    [{ mount: '/', size: 100, used: 20 }, { mount: '/custom home', size: 200, used: 30 }, { mount: '/mount;$literal', size: 300, used: 40 }]
);
console.log('PASS argv-safe configured disks and whitespace-safe actual mount parsing');

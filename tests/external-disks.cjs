const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const {spawnSync} = require('node:child_process');

const work = fs.mkdtempSync(path.join(process.env.TMPDIR, 'zs-extdisks.'));
console.log('Retained external disk scratch:', work);
const source = fs.readFileSync(__dirname + '/../shell/SysStats.qml', 'utf8');
const command = source.match(/id: extraStatsProcess\n        command: (.+)/)[1];
const sysstatsScriptPath = path.join(work, 'sysstats.sh');
const context = vm.createContext({Theme: {diskMounts: ['/', '/mnt/NVME']}, sysstatsScriptPath});
context.root = context;
fs.copyFileSync(__dirname + '/../shell/scripts/sysstats.sh', sysstatsScriptPath);

function writeExecutable(name, contents) {
    const file = path.join(work, name);
    fs.writeFileSync(file, contents, {mode: 0o700});
    return file;
}

function findJq() {
    const onPath = spawnSync('/bin/sh', ['-c', 'command -v jq'], {encoding: 'utf8'}).stdout.trim();
    if (onPath)
        return onPath;
    for (const entry of fs.readdirSync('/nix/store')) {
        const candidate = path.join('/nix/store', entry, 'bin/jq');
        if (/-jq-[^-]+-bin$/.test(entry) && fs.existsSync(candidate))
            return candidate;
    }
    return null;
}

const jq = findJq();
assert(jq, 'jq must be available for the system monitor disk discovery test');
fs.symlinkSync(jq, path.join(work, 'jq'));

writeExecutable('cat', '#!/bin/sh\nexit 1\n');
writeExecutable('lsblk', `#!${process.execPath}
const fs = require('node:fs');
process.stdout.write(fs.readFileSync(require('node:path').join(__dirname, 'lsblk.json'), 'utf8'));
`);
writeExecutable('df', `#!${process.execPath}
const fs = require('node:fs');
const path = require('node:path');
const args = process.argv.slice(2);
fs.appendFileSync(process.env.ZS_TRACE, JSON.stringify(args) + '\\n');
const rows = JSON.parse(fs.readFileSync(path.join(__dirname, 'df.json'), 'utf8'));
console.log('Mounted on Size Used');
const separator = args.indexOf('--');
for (const mount of args.slice(separator + 1)) {
    if (rows[mount])
        console.log(mount + ' ' + rows[mount][0] + ' ' + rows[mount][1]);
}
`);

fs.writeFileSync(path.join(work, 'lsblk.json'), JSON.stringify({blockdevices: [
    {name: 'sda', type: 'disk', mountpoints: [], children: [
        {name: 'sda1', type: 'part', mountpoints: ['/boot']},
        {name: 'sda2', type: 'part', mountpoints: ['/home', '/nix/store', '/nix', '/']}
    ]},
    {name: 'zram0', type: 'disk', mountpoints: ['[SWAP]']},
    {name: 'loop0', type: 'loop', mountpoints: ['/snap/foo']},
    {name: 'nvme0n1', type: 'disk', mountpoints: [], children: [
        {name: 'nvme0n1p1', type: 'part', mountpoints: ['/mnt/NVME']}
    ]},
    {name: 'sdb', type: 'disk', mountpoints: [], children: [
        {name: 'sdb1', type: 'part', mountpoints: ['/run/media/user/USB drive']}
    ]},
    {name: 'sdc', type: 'disk', mountpoints: [], children: [
        {name: 'sdc1', type: 'part', mountpoints: ['/run/media/user/My Disk;$HOME']}
    ]},
    {name: 'sdd', type: 'disk', mountpoints: [], children: [
        {name: 'sdd1', type: 'part', mountpoints: ['/mnt/backup/sub', '/mnt/backup']}
    ]}
]}));
fs.writeFileSync(path.join(work, 'df.json'), JSON.stringify({
    '/': [4000, 1000],
    '/mnt/NVME': [8000, 2000],
    '/run/media/user/USB drive': [16000, 4000],
    '/run/media/user/My Disk;$HOME': [32000, 8000],
    '/mnt/backup': [64000, 16000]
}));

const tail = spawnSync('/bin/sh', ['-c', 'command -v tail'], {encoding: 'utf8'}).stdout.trim();
fs.symlinkSync(tail, path.join(work, 'tail'));
const environment = {PATH: work, HOME: '/home/user', ZS_TRACE: path.join(work, 'trace')};

vm.runInContext(source.match(/^    function parseExtraStats\([^\n]*\) \{[\s\S]*?^    \}/m)[0], context);

const args = Array.from(vm.runInContext(command, context));
const result = spawnSync('/bin/sh', args.slice(1), {encoding: 'utf8', env: environment});
assert.equal(result.status, 0, result.stderr);
const calls = fs.readFileSync(environment.ZS_TRACE, 'utf8').trim().split('\n').map(line => JSON.parse(line));
assert.deepEqual(calls, [
    ['-B1', '--output=target,size,used', '--', '/', '/mnt/NVME'],
    ['-B1', '--output=target,size,used', '--', '/mnt/backup'],
    ['-B1', '--output=target,size,used', '--', '/run/media/user/My Disk;$HOME'],
    ['-B1', '--output=target,size,used', '--', '/run/media/user/USB drive']
], 'Configured mounts stay first and other mounted disks are queried separately');
context.parseExtraStats(result.stdout);
assert.deepEqual(JSON.parse(JSON.stringify(context.disks)), [
    {mount: '/', size: 4000, used: 1000},
    {mount: '/mnt/NVME', size: 8000, used: 2000},
    {mount: '/mnt/backup', size: 64000, used: 16000},
    {mount: '/run/media/user/My Disk;$HOME', size: 32000, used: 8000},
    {mount: '/run/media/user/USB drive', size: 16000, used: 4000}
], 'Only extra disks outside the system disk appear, with special mount names preserved');

context.Theme.diskMounts = [];
fs.rmSync(environment.ZS_TRACE, {force: true});
const hiddenArgs = Array.from(vm.runInContext(command, context));
const hidden = spawnSync('/bin/sh', hiddenArgs.slice(1), {encoding: 'utf8', env: environment});
assert.equal(hidden.status, 0, hidden.stderr);
assert.equal(fs.existsSync(environment.ZS_TRACE), false, 'An empty diskMounts list must not query any disks');
context.parseExtraStats(hidden.stdout);
assert.deepEqual(JSON.parse(JSON.stringify(context.disks)), [], 'An empty diskMounts list must hide all disk rows');
console.log('PASS configured mounts plus other mounted disks, special paths, and empty-list hide');

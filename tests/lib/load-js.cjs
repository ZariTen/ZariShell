const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const repoRoot = path.resolve(__dirname, '../..');

// Load a Qt/QML `.pragma library` JS file into an isolated Node vm context.
function loadJs(relativePath, globals = {}) {
    const filePath = path.join(repoRoot, relativePath);
    const source = fs.readFileSync(filePath, 'utf8').replace(/^\.pragma library\s*/m, '');
    const context = vm.createContext({ ...globals });
    vm.runInContext(`
        String.prototype.arg = function(value) {
            const matches = this.match(/%\\d+/g);
            if (!matches) return String(this);
            const lowest = matches.reduce((min, tok) => Number(tok.slice(1)) < Number(min.slice(1)) ? tok : min);
            return this.replaceAll(lowest, String(value));
        };
    `, context);
    vm.runInContext(source, context, { filename: filePath });
    return context;
}

module.exports = { loadJs, repoRoot };

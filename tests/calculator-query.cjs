const assert = require('node:assert/strict');
const { loadJs } = require('./lib/load-js.cjs');

const CalculatorQuery = loadJs('shell/lib/CalculatorQuery.js');
for (const [query, expected] of [
    ['2 + 2', '2 + 2'], ['(3*4)/2', '(3*4)/2'], ['-2^3', '-2^3'],
    ['= sqrt(81)', 'sqrt(81)'], ['= -sqrt(81)', '-sqrt(81)'], ['= -pi', '-pi'],
    ['= 10 km to mi', '10 km to mi'], ['Firefox', ''], ['7zip', ''],
    ['org.gnome.Calculator', ''], ['foo-bar', ''], ['2', ''], ['', ''], ['=', ''],
    ['= --help', ''], ['2; touch /tmp/unsafe', ''], ['2+', ''], ['(2*3', ''],
    ['= sqrt(', ''], ['2**3', '']
]) {
    assert.equal(CalculatorQuery.expression(query), expected, query);
}
console.log('PASS calculator query detection preserves application searches');

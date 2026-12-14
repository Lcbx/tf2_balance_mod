const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');

function item(slot, searchText) {
  return {
    dataset: {search: searchText},
    hidden: false,
    querySelector: () => ({textContent: slot}),
  };
}

function section(name, items) {
  return {
    hidden: false,
    querySelector: () => ({textContent: name}),
    querySelectorAll: () => items,
  };
}

test('search combines class, slot and keywords without matching other fields as filters', () => {
  const search = {value: '', addEventListener: (_, listener) => { search.input = listener; }};
  const result = {};
  const noResults = {};
  const generalCard = item('Equipment', 'stock melee primary reserve ammo except spy');
  const general = {querySelectorAll: () => [generalCard]};
  const flare = item('Secondary', 'detonator secondary flare');
  const axe = item('Melee', 'fire axe melee primary reserve ammo');
  const milk = item('Secondary', 'mad milk secondary extinguish pyro');
  const sections = [section('Pyro', [flare, axe]), section('Scout', [milk])];
  const elements = {'#search': search, '#results': result, '#no-results': noResults,
    '#general': general, '.class-nav': {addEventListener() {}}};
  const document = {
    querySelector: selector => elements[selector],
    querySelectorAll: () => sections,
    addEventListener() {},
  };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, 'app.js'), 'utf8'), {document});

  function check(query, visible) {
    search.value = query;
    search.input();
    assert.deepEqual([generalCard, flare, axe, milk].map(card => !card.hidden), visible);
  }
  check('pyro secondary', [false, true, false, false]);
  check('secondary  PYRO flare', [false, true, false, false]);
  check('pyro primary', [false, false, false, false]);
  assert.equal(noResults.hidden, false);
  check('secondary milk', [false, false, false, true]);
  check('general ammo', [true, false, false, false]);
  check('', [true, true, true, true]);
  assert.equal(result.hidden, true);
});

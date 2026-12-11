import test from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {validateCatalog} from '../catalog.mjs';
const catalog = JSON.parse(await readFile(new URL('../catalog.json', import.meta.url), 'utf8'));
test('supplied catalogue is valid and keeps all original listings', () => {
  assert.equal(validateCatalog(catalog), catalog);
  for (let i=1;i<=6;i++) assert.ok(catalog.destinations.some(d => d.id === `d${i}`));
  for (let i=1;i<=5;i++) assert.ok(catalog.packages.some(p => p.id === `p${i}`));
  assert.equal(catalog.destinations.length, 14); assert.equal(catalog.packages.length, 8);
});
test('rejects duplicate ids that could overwrite a listing', () => {
  const d = structuredClone(catalog); d.packages.push(d.packages[0]); assert.throws(() => validateCatalog(d), /duplicate/);
});
test('rejects corrupt prices and currencies', () => {
  for (const bad of [-10, 0, NaN, Infinity, '1299']) {
    const d = structuredClone(catalog); d.packages[0].pricePerPerson = bad;
    assert.throws(() => validateCatalog(d), /price/);
  }
  const d = structuredClone(catalog); d.packages[0].currency = 'INVALID'; assert.throws(() => validateCatalog(d), /currency/);
});
test('rejects invalid duration and image links', () => {
  const d = structuredClone(catalog); d.packages[0].durationDays = 1.5; assert.throws(() => validateCatalog(d), /duration/);
  d.packages[0].durationDays = 7; d.destinations[0].imageUrl = 'javascript:alert(1)'; assert.throws(() => validateCatalog(d), /HTTPS/);
});
test('rejects impossible ratings and review counts', () => {
  const d = structuredClone(catalog); d.destinations[0].rating = 6; assert.throws(() => validateCatalog(d), /rating/);
  d.destinations[0].rating = 4; d.destinations[0].reviewCount = -1; assert.throws(() => validateCatalog(d), /review/);
});
test('every package has a complete customizable schedule with no more than 60 stops', () => {
  for (const p of catalog.packages) {
    assert.equal(p.dayPlan.length, p.durationDays);
    assert.ok(p.dayPlan.reduce((n,d) => n+d.activities.length,0) <= 60);
  }
  for (const bad of [[], [null], [{day:1,title:'Broken',activities:null}]]) {
    const d=structuredClone(catalog); d.packages[0].dayPlan=bad;
    assert.throws(() => validateCatalog(d), /day plan/);
  }
});
test('discovery tags and budget currency are validated', () => {
  for (const patch of [{categories:['unknown']},{group:'unknown'},{budgetPerDay:-1},{budgetCurrency:'EUR'}]) {
    const d=structuredClone(catalog); Object.assign(d.destinations[0],patch);
    assert.throws(() => validateCatalog(d));
  }
});

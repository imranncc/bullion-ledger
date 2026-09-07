import test from 'node:test';
import assert from 'node:assert/strict';
import type { Portfolio, Quote } from './types';

// The file URL keeps tests runnable with Node type stripping without a TS loader.
const { validatePortfolio } = await import(new URL('./engine.ts', import.meta.url).href);

const NOW = '2026-11-15T17:00:00.000Z';
const quote = (at = NOW): Quote => ({ goldCad: 3_000, silverCad: 30, goldAt: at, silverAt: at, fetchedAt: at, source: 'Test fixture' });
const portfolio = (): Portfolio => ({
  holdings: [
    { id: 'gold', metal: 'gold', name: 'Gold half ounce', quantity: 6, fineOzPerUnit: 0.5, costCad: 8_000, acquiredOn: '2024-02-29', notes: '' },
    { id: 'silver', metal: 'silver', name: 'Silver one ounce', quantity: 10, fineOzPerUnit: 1, costCad: null, acquiredOn: '', notes: '' },
  ],
  rules: { enabled: true, targetSilverPct: 10, lowerSilverPct: 7.5, upperSilverPct: 12.5, reviewDay: 15, minimumTradeCad: 250 },
});
const near = (actual: number, expected: number) => assert.ok(Math.abs(actual - expected) < 1e-8, `${actual} ≠ ${expected}`);

test('validates and copies holdings without coercing strings to numbers', () => {
  const input = portfolio();
  input.holdings[0].name = '  Gold half ounce  ';
  const output = validatePortfolio(input);
  assert.equal(output.holdings[0].name, 'Gold half ounce');
  assert.notEqual(output.holdings, input.holdings);
  assert.notEqual(output.rules, input.rules);
  const invalid = { ...input, holdings: [{ ...input.holdings[0], quantity: '6' }] };
  assert.throws(() => validatePortfolio(invalid), /quantity/);
});

test('rejects malformed or unreasonable holdings', () => {
  assert.throws(() => validatePortfolio(null), /Portfolio/);
  for (const quantity of [0, -1, 1.5, 100_001, NaN, Infinity]) {
    const p = portfolio();
    p.holdings[0].quantity = quantity;
    assert.throws(() => validatePortfolio(p), /quantity/);
  }
  for (const ounces of [0, -1, 10_001, NaN, Infinity]) {
    const p = portfolio();
    p.holdings[0].fineOzPerUnit = ounces;
    assert.throws(() => validatePortfolio(p), /fine troy ounces/);
  }
  for (const cost of [-1, NaN, Infinity]) {
    const p = portfolio();
    p.holdings[0].costCad = cost;
    assert.throws(() => validatePortfolio(p), /CAD cost/);
  }
  const duplicate = portfolio();
  duplicate.holdings[1].id = duplicate.holdings[0].id;
  assert.throws(() => validatePortfolio(duplicate), /unique/);
  for (const [field, value] of [['name', ''], ['name', 'a'.repeat(161)], ['id', 'a'.repeat(129)], ['notes', 'a'.repeat(2001)], ['metal', 'platinum']]) {
    const p = portfolio();
    Object.assign(p.holdings[0], { [field]: value });
    assert.throws(() => validatePortfolio(p));
  }
});

test('accepts real leap dates and rejects normalized/impossible dates', () => {
  assert.equal(validatePortfolio(portfolio()).holdings[0].acquiredOn, '2024-02-29');
  for (const date of ['2025-02-29', '2024-04-31', '11/15/2026', '2026-13-01', '2026-1-01']) {
    const p = portfolio();
    p.holdings[0].acquiredOn = date;
    assert.throws(() => validatePortfolio(p), /date/);
  }
});

test('validates strict allocation order, review days, and finite minimums', () => {
  for (const changes of [
    { lowerSilverPct: -1 }, { upperSilverPct: 101 }, { lowerSilverPct: 10 },
    { targetSilverPct: 12.5 }, { targetSilverPct: NaN }, { reviewDay: 0 },
    { reviewDay: 29 }, { reviewDay: 1.5 }, { minimumTradeCad: -1 },
    { minimumTradeCad: Infinity }, { enabled: 'yes' },
  ]) {
    const p = portfolio();
    Object.assign(p.rules, changes);
    assert.throws(() => validatePortfolio(p));
  }
  const p = portfolio();
  p.rules.lowerSilverPct = 0;
  p.rules.upperSilverPct = 100;
  p.rules.minimumTradeCad = 0;
  assert.deepEqual(validatePortfolio(p), p);
});


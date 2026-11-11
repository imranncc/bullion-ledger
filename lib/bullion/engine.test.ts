import test from 'node:test';
import assert from 'node:assert/strict';
import type { Portfolio, Quote } from './types';

// The file URL keeps tests runnable with Node type stripping without a TS loader.
const { validatePortfolio, valuePortfolio, quoteIsFresh, evaluate } = await import(new URL('./engine.ts', import.meta.url).href);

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

test('calculates fine ounces, CAD spot values and the exchange needed', () => {
  const values = valuePortfolio(portfolio(), quote());
  assert.equal(values.goldOz, 3);
  assert.equal(values.silverOz, 10);
  assert.equal(values.goldCad, 9_000);
  assert.equal(values.silverCad, 300);
  assert.equal(values.totalCad, 9_300);
  near(values.silverPct, 300 / 9_300 * 100);
  assert.equal(values.drift, 'low');
  assert.equal(values.rebalanceCad, 630);
  assert.equal(values.newPurchaseCad, 700);
  near((values.silverCad + values.newPurchaseCad) / (values.totalCad + values.newPurchaseCad), 0.1);
});

test('new gold purchase uses the changed denominator when silver is overweight', () => {
  const p = portfolio();
  p.holdings[1].quantity = 100;
  const values = valuePortfolio(p, quote());
  assert.equal(values.silverPct, 25);
  assert.equal(values.drift, 'high');
  assert.equal(values.rebalanceCad, 1_800);
  assert.equal(values.newPurchaseCad, 18_000);
  near(values.silverCad / (values.totalCad + values.newPurchaseCad), 0.1);
});

test('an exact target has no trade, and band boundaries remain inside', () => {
  const p = portfolio();
  p.holdings[0].quantity = 6;
  p.holdings[0].fineOzPerUnit = 0.5;
  p.holdings[1].quantity = 100;
  const prices = { ...quote(), goldCad: 3_000, silverCad: 10 };
  assert.equal(valuePortfolio(p, prices).rebalanceCad, 0);
  assert.equal(valuePortfolio(p, prices).newPurchaseCad, 0);
  const values = valuePortfolio(p, quote());
  p.rules.upperSilverPct = values.silverPct;
  assert.equal(valuePortfolio(p, quote()).drift, 'inside');
  p.rules.lowerSilverPct = values.silverPct;
  p.rules.upperSilverPct = 30;
  assert.equal(valuePortfolio(p, quote()).drift, 'inside');
});

test('empty holdings have zero values and invalid prices never produce valuations', () => {
  const p = portfolio();
  p.holdings = [];
  assert.deepEqual(valuePortfolio(p, quote()), { goldOz: 0, silverOz: 0, goldCad: 0, silverCad: 0, totalCad: 0, silverPct: 0, drift: 'empty', rebalanceCad: 0, newPurchaseCad: 0 });
  for (const goldCad of [0, -1, NaN, Infinity]) assert.throws(() => valuePortfolio(p, { ...quote(), goldCad }));
});

test('freshness checks both metal timestamps, fetched time, price validity and skew', () => {
  assert.equal(quoteIsFresh(quote(), NOW), true);
  assert.equal(quoteIsFresh(quote(), new Date(NOW)), true);
  assert.equal(quoteIsFresh(quote(), Date.parse(NOW)), true);
  assert.equal(quoteIsFresh(quote('2026-11-14T17:00:00.000Z'), NOW), true);
  assert.equal(quoteIsFresh(quote('2026-11-14T16:59:59.999Z'), NOW), false);
  assert.equal(quoteIsFresh(quote('2026-11-15T17:05:00.000Z'), NOW), true);
  assert.equal(quoteIsFresh(quote('2026-11-15T17:05:00.001Z'), NOW), false);
  assert.equal(quoteIsFresh({ ...quote(), silverAt: '2026-11-15T16:45:00Z' }, NOW), true);
  assert.equal(quoteIsFresh({ ...quote(), silverAt: '2026-11-15T16:44:59Z' }, NOW), false);
  assert.equal(quoteIsFresh({ ...quote(), goldAt: '2026-11-01T00:00:00Z' }, NOW), false);
  assert.equal(quoteIsFresh({ ...quote(), fetchedAt: 'invalid' }, NOW), false);
  assert.equal(quoteIsFresh({ ...quote(), silverCad: 0 }, NOW), false);
  assert.equal(quoteIsFresh({ ...quote(), goldCad: NaN }, NOW), false);
  assert.equal(quoteIsFresh(quote(), 'invalid'), false);
});

test('review requires every gate and reports a review, never a promised return', () => {
  const p = portfolio();
  const result = evaluate(p, quote(), NOW);
  assert.equal(result.eligible, true);
  assert.equal(result.reason, 'review');
  assert.equal(result.monthKey, '2026-11');
  assert.match(result.title, /silver allocation/);
  assert.match(result.body, /gold for silver/);
  assert.match(result.body, /nominal spot values, before transaction costs/);
  assert.equal(evaluate({ ...p, rules: { ...p.rules, enabled: false } }, quote(), NOW).reason, 'disabled');
  assert.equal(evaluate({ ...p, holdings: [] }, quote(), NOW).reason, 'empty');
  assert.equal(evaluate(p, quote('2026-11-10T17:00:00Z'), NOW).reason, 'stale-quote');
  assert.equal(evaluate({ ...p, rules: { ...p.rules, minimumTradeCad: 631 } }, quote(), NOW).reason, 'below-minimum');
  assert.equal(evaluate({ ...p, rules: { ...p.rules, minimumTradeCad: 630 } }, quote(), NOW).eligible, true);
  assert.equal(evaluate({ ...p, rules: { ...p.rules, lowerSilverPct: 1 } }, quote(), NOW).reason, 'inside-band');
  assert.equal(evaluate(p, quote(), 'invalid').reason, 'invalid-time');
});

test('the review window uses Toronto dates and remains open after the chosen day', () => {
  const p = portfolio();
  const before = '2026-11-15T04:59:59Z';
  assert.equal(evaluate(p, quote(before), before).reason, 'before-review-day');
  const start = '2026-11-15T05:00:00Z';
  assert.equal(evaluate(p, quote(start), start).eligible, true);
  const late = '2026-11-29T17:00:00Z';
  assert.equal(evaluate(p, quote(late), late).eligible, true);
  const summer = '2026-07-15T04:00:00Z';
  assert.equal(evaluate(p, quote(summer), summer).eligible, true);
  const lastMonth = '2026-11-01T03:59:59Z';
  assert.equal(evaluate(p, quote(lastMonth), lastMonth).monthKey, '2026-10');
  const nextMonth = '2026-11-01T04:00:00Z';
  assert.equal(evaluate(p, quote(nextMonth), nextMonth).monthKey, '2026-11');
  assert.equal(evaluate(p, quote(nextMonth), nextMonth).reason, 'before-review-day');
});

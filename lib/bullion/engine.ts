import type { Holding, Portfolio, Quote, Rules } from './types';

export type PortfolioValue = {
  goldOz: number;
  silverOz: number;
  goldCad: number;
  silverCad: number;
  totalCad: number;
  silverPct: number;
  drift: 'low' | 'high' | 'inside' | 'empty';
  rebalanceCad: number;
  newPurchaseCad: number;
};

export type Evaluation = {
  eligible: boolean;
  title: string;
  body: string;
  monthKey: string;
  reason: 'disabled' | 'empty' | 'stale-quote' | 'before-review-day' | 'inside-band' | 'below-minimum' | 'review' | 'invalid-time';
};

type ClockValue = Date | number | string;
const HOUR = 60 * 60 * 1_000;
const MINUTE = 60 * 1_000;

function object(value: unknown, label: string): Record<string, unknown> {
  if (!value || typeof value !== 'object' || Array.isArray(value)) {
    throw new Error(`${label} must be an object.`);
  }
  return value as Record<string, unknown>;
}

function text(value: unknown, label: string, maximum: number, required = false): string {
  if (typeof value !== 'string') throw new Error(`${label} must be text.`);
  const result = value.trim();
  if ((required && result.length === 0) || result.length > maximum) {
    throw new Error(`${label} must contain ${required ? '1' : '0'}–${maximum} characters.`);
  }
  return result;
}

function number(value: unknown, label: string, minimum = 0, maximum = Infinity): number {
  if (typeof value !== 'number' || !Number.isFinite(value) || value < minimum || value > maximum) {
    throw new Error(`${label} must be a finite number between ${minimum} and ${maximum === Infinity ? 'the supported numeric limit' : maximum}.`);
  }
  return value;
}

function integer(value: unknown, label: string, minimum: number, maximum: number): number {
  const result = number(value, label, minimum, maximum);
  if (!Number.isInteger(result)) throw new Error(`${label} must be a whole number.`);
  return result;
}

function calendarDate(value: unknown, label: string): string {
  const result = text(value, label, 10);
  if (result === '') return result;
  if (!/^\d{4}-\d{2}-\d{2}$/.test(result)) throw new Error(`${label} must use YYYY-MM-DD or be empty.`);
  const parsed = new Date(`${result}T00:00:00.000Z`);
  if (!Number.isFinite(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== result) {
    throw new Error(`${label} must be a valid calendar date.`);
  }
  return result;
}

/** Validate untrusted saved/imported data and return a fresh, normalized object. */
export function validatePortfolio(input: unknown): Portfolio {
  const candidate = object(input, 'Portfolio');
  if (!Array.isArray(candidate.holdings) || candidate.holdings.length > 1_000) {
    throw new Error('Holdings must be a list containing at most 1,000 entries.');
  }
  const ids = new Set<string>();
  const holdings: Holding[] = candidate.holdings.map((entry: unknown, index: number) => {
    const label = `Holding ${index + 1}`;
    const value = object(entry, label);
    const id = text(value.id, `${label} ID`, 128, true);
    if (ids.has(id)) throw new Error(`${label} ID must be unique.`);
    ids.add(id);
    if (value.metal !== 'gold' && value.metal !== 'silver') throw new Error(`${label} metal must be gold or silver.`);
    const fineOzPerUnit = number(value.fineOzPerUnit, `${label} fine troy ounces`, Number.MIN_VALUE, 10_000);
    return {
      id,
      metal: value.metal,
      name: text(value.name, `${label} name`, 160, true),
      quantity: integer(value.quantity, `${label} quantity`, 1, 100_000),
      fineOzPerUnit,
      costCad: value.costCad === null ? null : number(value.costCad, `${label} CAD cost`),
      acquiredOn: calendarDate(value.acquiredOn, `${label} acquisition date`),
      notes: text(value.notes, `${label} notes`, 2_000),
    };
  });

  const value = object(candidate.rules, 'Rules');
  if (typeof value.enabled !== 'boolean') throw new Error('Rules enabled must be true or false.');
  const rules: Rules = {
    enabled: value.enabled,
    targetSilverPct: number(value.targetSilverPct, 'Target silver percentage', 0, 100),
    lowerSilverPct: number(value.lowerSilverPct, 'Lower silver percentage', 0, 100),
    upperSilverPct: number(value.upperSilverPct, 'Upper silver percentage', 0, 100),
    reviewDay: integer(value.reviewDay, 'Monthly review day', 1, 28),
    minimumTradeCad: number(value.minimumTradeCad, 'Minimum CAD trade'),
  };
  if (!(rules.lowerSilverPct < rules.targetSilverPct && rules.targetSilverPct < rules.upperSilverPct)) {
    throw new Error('Silver percentages must satisfy lower < target < upper, within 0–100%.');
  }
  return { holdings, rules };
}

function positivePrice(value: unknown): value is number {
  return typeof value === 'number' && Number.isFinite(value) && value > 0;
}

/** Values use fine troy ounces and CAD per fine troy ounce, before costs/taxes. */
export function valuePortfolio(portfolio: Portfolio, quote: Quote): PortfolioValue {
  if (!positivePrice(quote.goldCad) || !positivePrice(quote.silverCad)) {
    throw new Error('Gold and silver CAD prices must both be positive and finite.');
  }
  let goldOz = 0;
  let silverOz = 0;
  for (const holding of portfolio.holdings) {
    const ounces = holding.quantity * holding.fineOzPerUnit;
    if (holding.metal === 'gold') goldOz += ounces;
    else silverOz += ounces;
  }
  const goldCad = goldOz * quote.goldCad;
  const silverCad = silverOz * quote.silverCad;
  const totalCad = goldCad + silverCad;
  if (!Number.isFinite(totalCad)) throw new Error('Portfolio spot value exceeds the supported numeric limit.');
  if (totalCad === 0 && portfolio.holdings.length) throw new Error("Position too small to value.");
  const silverPct = totalCad === 0 ? 0 : silverCad / totalCad * 100;
  const target = portfolio.rules.targetSilverPct / 100;
  const difference = silverCad - totalCad * target;
  const drift: PortfolioValue['drift'] = totalCad === 0 ? 'empty'
    : silverPct < portfolio.rules.lowerSilverPct ? 'low'
    : silverPct > portfolio.rules.upperSilverPct ? 'high'
    : 'inside';
  // New money changes the denominator, unlike exchanging equal CAD values.
  const newPurchaseCad = difference < 0 ? -difference / (1 - target)
    : difference > 0 ? difference / target : 0;
  if (!Number.isFinite(newPurchaseCad)) throw new Error("Purchase amount exceeds numeric limits.");
  return {
    goldOz, silverOz, goldCad, silverCad, totalCad, silverPct, drift,
    rebalanceCad: Math.abs(difference),
    newPurchaseCad,
  };
}

function clockMilliseconds(now: ClockValue): number {
  return now instanceof Date ? now.getTime() : typeof now === 'number' ? now : Date.parse(now);
}

function observedAt(value: string) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}T(?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d(?:\.\d+)?(?:Z|[+-]\d{2}:\d{2})$/.test(value)) return NaN;
  const day = new Date(value.slice(0,10)+'T00:00:00Z');
  if (!Number.isFinite(day.getTime()) || day.toISOString().slice(0,10)!==value.slice(0,10)) return NaN;
  return Date.parse(value);
}

/** Both metals must be recent and aligned; the download time alone is insufficient. */
export function quoteIsFresh(quote: Quote, now: ClockValue): boolean {
  if (!positivePrice(quote.goldCad) || !positivePrice(quote.silverCad)) return false;
  const current = clockMilliseconds(now);
  if (!Number.isFinite(current)) return false;
  const timestamps = [quote.goldAt, quote.silverAt, quote.fetchedAt].map((value) => {
    return observedAt(value);
  });
  if (!timestamps.every((time) => Number.isFinite(time) && current - time <= 24 * HOUR && time - current <= 5 * MINUTE)) return false;
  return Math.abs(timestamps[0] - timestamps[1]) <= 15 * MINUTE;
}

/** A monthly review window, with notification deduplication handled by the caller. */
export function evaluate(portfolio: Portfolio, quote: Quote, now: ClockValue): Evaluation {
  const current = clockMilliseconds(now);
  if (!Number.isFinite(current)) {
    return { eligible: false, title: 'Review unavailable', body: 'The current time could not be verified.', monthKey: '', reason: 'invalid-time' };
  }
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'America/Toronto', year: 'numeric', month: '2-digit', day: '2-digit',
  }).formatToParts(new Date(current));
  const part = (type: string) => parts.find((entry) => entry.type === type)?.value ?? '';
  const monthKey = `${part('year')}-${part('month')}`;
  const result = (reason: Evaluation['reason'], body: string): Evaluation => ({ eligible: false, title: 'No rebalance review due', body, monthKey, reason });
  if (!portfolio.rules.enabled) return result('disabled', 'Monthly rebalance reviews are turned off.');
  if (portfolio.holdings.length === 0) return result('empty', 'Add your holdings before enabling portfolio reviews.');
  if (!quoteIsFresh(quote, now)) return result('stale-quote', 'A fresh, aligned gold and silver quote is needed before a review can be raised.');
  const values = valuePortfolio(portfolio, quote);
  if (values.drift === 'empty') return result('empty', 'Your portfolio has no spot value to review.');
  if (Number(part('day')) < portfolio.rules.reviewDay) return result('before-review-day', `The monthly review window starts on day ${portfolio.rules.reviewDay} in Toronto.`);
  if (values.drift === 'inside') return result('inside-band', 'Your silver allocation is within the configured review band.');
  if (values.rebalanceCad < portfolio.rules.minimumTradeCad) return result('below-minimum', 'The nominal exchange amount is below your configured minimum trade.');
  const direction = values.drift === 'low' ? 'gold for silver' : 'silver for gold';
  const amount = new Intl.NumberFormat('en-CA', { style: 'currency', currency: 'CAD', maximumFractionDigits: 0 }).format(values.rebalanceCad);
  return {
    eligible: true,
    title: `Review your ${values.drift === 'low' ? 'silver' : 'gold'} allocation`,
    body: `Silver is ${values.silverPct.toFixed(1)}% of your metals, ${values.drift === 'low' ? 'below' : 'above'} your review band. Exchanging approximately ${amount} CAD of ${direction} would move it toward your ${portfolio.rules.targetSilverPct}% target. Alternatively, adding new money to the underweight metal can restore the balance without selling. This is a review flag using nominal spot values, before transaction costs and taxes. Confirm your actual buy/sell quotes and whole-bar or coin sizes before acting.`,
    monthKey,
    reason: 'review',
  };
}

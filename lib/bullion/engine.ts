import type { Holding, Portfolio, Quote, Rules } from './types';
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


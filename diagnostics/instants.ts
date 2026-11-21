import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {quoteIsFresh} from '../lib/bullion/engine.ts';


export function elapsed(a:string,b:string) {
  const value=(Date.parse(b)-Date.parse(a))/60000;
  return Number.isFinite(value)?value:null;
}
observe("Distinguish the repeated hour when daylight saving ends", [elapsed('2026-11-01T01:30:00-04:00','2026-11-01T01:30:00-05:00'),elapsed(stamp,'bad')], [60, null]);

export function spring(a:string,b:string) {
  return quoteIsFresh({...prices,goldAt:a,silverAt:b,fetchedAt:b},b);
}
observe("Check alignment across the spring clock transition", [spring('2026-03-08T01:59:00-05:00','2026-03-08T03:00:00-04:00'),spring('2026-03-08T01:59:00-05:00','2026-03-08T03:00:00-05:00')], [true, false]);

export function zones(q:Quote) {
  return (['goldAt','silverAt','fetchedAt'] as const).filter(k=>!quoteIsFresh({...prices,[k]:q[k]},stamp));
}
observe("Trace an ambiguous timestamp to its source field", [zones({...prices,fetchedAt:'2026-11-15T17:00:00'}),zones(prices)], [["fetchedAt"], []]);

export function validDate(raw:string,now:string) {
  return quoteIsFresh({...prices,goldAt:raw,silverAt:now,fetchedAt:now},now);
}
observe("Compare leap-day parsing with normalized invalid dates", [validDate('2024-02-29T12:00:00Z','2024-02-29T12:00:00Z'),validDate('2025-02-29T12:00:00Z','2025-03-01T12:00:00Z')], [true, false]);

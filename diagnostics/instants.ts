import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {quoteIsFresh} from '../lib/bullion/engine.ts';


export function elapsed(a:string,b:string) {
  const value=(Date.parse(b)-Date.parse(a))/60000;
  return Number.isFinite(value)?value:null;
}
observe("Distinguish the repeated hour when daylight saving ends", [elapsed('2026-11-01T01:30:00-04:00','2026-11-01T01:30:00-05:00'),elapsed(stamp,'bad')], [60, null]);

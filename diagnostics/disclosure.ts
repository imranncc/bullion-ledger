import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {portable} from '../ledger.ts';


export function extras(obj:object) {
  const keys=new Set(['app','synthetic','exportedAt','currency','holdings','rules']);
  return Object.keys(obj).filter(k=>!keys.has(k));
}
observe("Audit portable field names independently of values", [extras(portable(book,new Date(stamp))),extras({revision:1,alerts:[]})], [[], ["revision", "alerts"]]);

export function counts(p:Portfolio) {
  const tally={gold:0,silver:0};
  for(const row of p.holdings)tally[row.metal]+=row.quantity;
  return tally;
}
observe("Generate a shareable count summary without names or costs", [counts({...book,holdings:[bar,coin]}),counts({...book,holdings:[]})], [{"gold": 2, "silver": 10}, {"gold": 0, "silver": 0}]);

export function times(p:Portfolio,date:Date) {
  const payload=portable(p,date);
  return [payload.exportedAt,'quote' in payload,'fetchedAt' in payload];
}
observe("Separate export time from the observation date", [times(book,new Date('2026-11-16T00:00:00Z'))], [["2026-11-16T00:00:00.000Z", false, false]]);

export function independent(p:Portfolio) {
  const out=portable(p,new Date(stamp));
  out.holdings[0].quantity=99;out.rules.enabled=false;
  return [p.holdings[0].quantity,p.rules.enabled];
}
observe("Detect accidental aliasing after portable serialization", [independent(book)], [[2, true]]);

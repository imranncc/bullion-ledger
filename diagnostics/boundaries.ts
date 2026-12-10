import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {valuePortfolio,evaluate} from '../lib/bullion/engine.ts';


export function upper(oz:number) {
  const p={...book,holdings:[{...bar,quantity:7},{...coin,quantity:1,fineOzPerUnit:oz}]};
  return valuePortfolio(p,prices).drift;
}
observe("Check strict drift on both sides of the upper edge", [[49.999,50,50.001].map(upper)], [["inside", "inside", "high"]]);

export function lower(oz:number) {
  const p={...book,holdings:[{...bar,quantity:1,fineOzPerUnit:3.7},{...coin,quantity:1,fineOzPerUnit:oz}]};
  return valuePortfolio(p,prices).drift;
}
observe("Contrast the lower ledger edge with an inclusive reset", [[29.999,30,30.001].map(lower)], [["low", "inside", "inside"]]);

export function research(row:object) {
  return evaluate(book,row as Quote,stamp).reason;
}
observe("Keep research metadata outside the CAD adapter", [research({gsr:100}),research({gold_usd:3000,silver_usd:30}),research(prices)], ["stale-quote", "stale-quote", "review"]);

export function size(quantity:number) {
  const p={...book,holdings:[{...bar,quantity}]};
  return [valuePortfolio(p,prices).silverPct,evaluate(p,prices,stamp).reason];
}
observe("Show when equal percentages imply different review outcomes", [size(1),size(2)], [[0, "below-minimum"], [0, "review"]]);

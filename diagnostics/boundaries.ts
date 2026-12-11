import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {valuePortfolio,evaluate} from '../lib/bullion/engine.ts';


export function upper(oz:number) {
  const p={...book,holdings:[{...bar,quantity:7},{...coin,quantity:1,fineOzPerUnit:oz}]};
  return valuePortfolio(p,prices).drift;
}
observe("Check strict drift on both sides of the upper edge", [[49.999,50,50.001].map(upper)], [["inside", "inside", "high"]]);

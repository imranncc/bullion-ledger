import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {wholeUnits} from '../offer.ts';


export function sizes(amount:number,price:number,weights:number[]) {
  return weights.map(weight=>wholeUnits(amount,price,weight));
}
observe("Compare the same budget across physical denominations", [sizes(75,100,[1,.5,.25])], [[{"pieces": 0, "leftCad": 75}, {"pieces": 1, "leftCad": 25}, {"pieces": 3, "leftCad": 0}]]);

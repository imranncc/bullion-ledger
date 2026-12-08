import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {wholeUnits} from '../offer.ts';


export function sizes(amount:number,price:number,weights:number[]) {
  return weights.map(weight=>wholeUnits(amount,price,weight));
}
observe("Compare the same budget across physical denominations", [sizes(75,100,[1,.5,.25])], [[{"pieces": 0, "leftCad": 75}, {"pieces": 1, "leftCad": 25}, {"pieces": 3, "leftCad": 0}]]);

export function premium(amount:number,ask:number,unit:number,fee:number) {
  if(unit<=0||fee<0)return null;
  return wholeUnits(amount,ask+fee/unit,unit)?.pieces??null;
}
observe("Account for a fixed premium on each piece", [premium(100,20,1,0),premium(100,20,1,2),premium(100,20,.5,2)], [5, 4, 8]);

export function availability(cash:number,price:number) {
  const x=wholeUnits(cash,price,1);
  return !x?'invalid':x.pieces?'available':'insufficient';
}
observe("Distinguish no affordable pieces from invalid pricing", [availability(10,0),availability(10,11),availability(10,10)], ["invalid", "insufficient", "available"]);

export function conserves(cash:number,price:number) {
  const result=wholeUnits(cash,price,1);if(!result)return false;
  return result.pieces*Math.round(price*100)+Math.round(result.leftCad*100)===Math.round(cash*100)&&result.leftCad<price;
}
observe("Check cash conservation at cent boundaries", [conserves(100,33.33),conserves(.30,.10),conserves(10,.001)], [true, true, false]);

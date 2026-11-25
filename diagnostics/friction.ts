import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {roundTrip} from '../offer.ts';


export function breakEven(start:number,forward:number,ask:number,fee:number) {
  return start>0&&forward>0&&ask>0&&fee>=0?(start*ask+fee)/forward:null;
}
observe("Solve for the reverse bid that restores the opening ounces", [breakEven(1,90,3040,20),breakEven(1,0,3040,20)], [34, null]);

export function decompose(fee:number) {
  const leg=(f:number)=>roundTrip(1,3000,30,27,3000,f)?.returned;
  const a=leg(0),b=leg(fee);return a==null||b==null?null:[Math.round((1-a)*10000),Math.round((a-b)*10000)];
}
observe("Separate spread loss from fixed fee loss", [decompose(30),decompose(0)], [[1000, 190], [1000, 0]]);

export function asymmetric(first:number,last:number) {
  const amount=(3000-first)/30;
  return first<0||last<0||amount*30<=last?null:+((amount*30-last)/3000).toFixed(4);
}
observe("Compare unequal fees on the two legs", [asymmetric(30,60),asymmetric(0,3000)], [0.97, null]);

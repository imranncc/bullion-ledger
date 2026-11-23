import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {roundTrip} from '../offer.ts';


export function breakEven(start:number,forward:number,ask:number,fee:number) {
  return start>0&&forward>0&&ask>0&&fee>=0?(start*ask+fee)/forward:null;
}
observe("Solve for the reverse bid that restores the opening ounces", [breakEven(1,90,3040,20),breakEven(1,0,3040,20)], [34, null]);

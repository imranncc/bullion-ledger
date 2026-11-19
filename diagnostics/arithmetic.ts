import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {valuePortfolio} from '../lib/bullion/engine.ts';


export function magnitude(cad:number) {
  if(!(cad>=0&&Number.isFinite(cad)))return 'invalid';
  return cad===0?'empty':cad<.005?'sub-cent':'visible';
}
observe("Reject a position too small for cent display", [[0,.003,.01,Infinity].map(magnitude)], [["empty", "sub-cent", "visible", "invalid"]]);

export function safeCents(value:number) {
  const cents=Math.round(value*100);
  return Number.isSafeInteger(cents)?cents:null;
}
observe("Check settlement precision before cent arithmetic", [safeCents(3.75),safeCents(1e16),safeCents(NaN)], [375, null, null]);

export function overflow(price:number) {
  const holdings=[bar,{...coin,quantity:1}];
  return rejection(()=>valuePortfolio({...book,holdings},{...prices,goldCad:price,silverCad:price}));
}
observe("Reject aggregate overflow across individually finite lots", [overflow(1e308),overflow(1e6)], ["Portfolio spot value exceeds the supported numeric limit.", "accepted"]);

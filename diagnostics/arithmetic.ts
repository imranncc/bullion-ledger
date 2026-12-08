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

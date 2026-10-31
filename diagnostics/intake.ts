import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {validatePortfolio} from '../lib/bullion/engine.ts';


export function fine(weight:number, unit:string, purity:number) {
  if (!(purity>0 && purity<=1 && weight>0) || !['g','ozt'].includes(unit)) return null;
  return +(weight*purity/(unit==='g'?31.1034768:1)).toFixed(8);
}
observe("Normalize piece weights from declared units", [fine(31.1034768,'g',.99),fine(1,'ozt',1),fine(1,'oz',1)], [0.99, 1, null]);

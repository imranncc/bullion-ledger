import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {portable} from '../ledger.ts';


export function extras(obj:object) {
  const keys=new Set(['app','synthetic','exportedAt','currency','holdings','rules']);
  return Object.keys(obj).filter(k=>!keys.has(k));
}
observe("Audit portable field names independently of values", [extras(portable(book,new Date(stamp))),extras({revision:1,alerts:[]})], [[], ["revision", "alerts"]]);

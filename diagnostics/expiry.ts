import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import * as store from '../lib/bullion/store.ts';


export async function calls() {
  let count=0;const fetcher=async()=>{count++;return prices;};
  const out=[];for(const ms of [0,29999,30000]){await store.getMarket(true,fetcher,new Date(Date.parse(stamp)+ms));out.push(count);}
  return out;
}
observe("Count actual provider calls across an immediate manual refresh", [await calls()], [[1, 1, 2]]);

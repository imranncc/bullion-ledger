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

export async function fallback() {
  const fail=async()=>{throw Error('offline');};
  const a=await store.getMarket(true,fail,new Date(Date.parse(stamp)+30000));
  const b=await store.getMarket(false,fail,new Date(stamp));
  return [a.stale,b.stale,a.quote?.goldCad===b.quote?.goldCad];
}
observe("Verify a failed refresh leaves the stored pair intact", [await fallback()], [[true, false, true]]);

export async function renew() {
  const now=new Date(Date.parse(stamp)+60000);
  await store.getMarket(true,async()=>({...prices,fetchedAt:now.toISOString()}),now);
  const pair=await store.getMarket(true,async()=>{throw Error('unexpected');},new Date(+now+29000));
  return [pair.stale,pair.quote?.fetchedAt];
}
observe("Restart the cache lifetime after a later fetch", [await renew()], [[false, "2026-11-15T17:01:00.000Z"]]);

export async function paused() {
  await store.savePortfolio('test',book,0);
  const result=await store.runCheck(async()=>({quote:prices,stale:true}));
  return [result.status,(await store.readPendingAlerts()).length];
}
observe("Check whether stale fallback can still trigger an alert", [await paused()], [["feed_unavailable", 0]]);

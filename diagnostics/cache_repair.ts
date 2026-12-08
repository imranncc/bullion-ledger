import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import * as store from '../lib/bullion/store.ts';
import {getDb} from '../db/index.ts';
import {marketQuotes, portfolios} from '../db/schema.ts';
async function inject(raw:string){
 const db=getDb();
 await db.insert(marketQuotes).values({id:'current',payload:raw}).onConflictDoUpdate({target:marketQuotes.id,set:{payload:raw}});
}

export async function broken(value:unknown) {
  await inject(JSON.stringify(value));
  const res=await store.getMarket(false,async()=>{throw Error('offline');});
  return [res.stale,res.quote===null];
}
observe("Reject valid JSON with an unusable cached shape", [await broken([]),await broken({goldCad:50}),await broken(prices)], [[true, true], [true, true], [false, false]]);

export async function repair() {
  await inject('{');await store.getMarket();
  const next=await store.getMarket(false,async()=>{throw Error('offline');});
  return [next.stale,next.quote?.silverCad];
}
observe("Verify replacement reaches storage after a cache repair", [await repair()], [[false, 30]]);

export async function aged() {
  await inject(JSON.stringify(prices));
  const pair=await store.getMarket(false,async()=>{throw Error('offline');},new Date('2026-11-17T17:00:00Z'));
  return [pair.stale,pair.quote?.fetchedAt];
}
observe("Keep expired observations visible only as stale context", [await aged()], [[true, "2026-11-15T17:00:00.000Z"]]);

export async function poison() {
  await inject(JSON.stringify(prices));
  const res=await store.getMarket(true,async()=>({...prices,goldCad:1,silverAt:'bad'}),new Date(Date.parse(stamp)+31000));
  return [res.stale,(await store.getMarket()).quote?.goldCad];
}
observe("Reject a replacement whose observations no longer align", [await poison()], [[true, 3000]]);

import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import * as store from '../lib/bullion/store.ts';
import {getDb} from '../db/index.ts';
import {marketQuotes, portfolios} from '../db/schema.ts';
async function seed(id:string,raw:string){
 await getDb().insert(portfolios).values({userId:id,payload:raw,updatedAt:stamp});
}

export async function mixed() {
  await seed('disabled',JSON.stringify({...book,rules:{...book.rules,enabled:false}}));await seed('invalid','{}');
  await store.runCheck();const r=await store.readCheck();
  return [r.status,r.invalidPortfolios,r.portfoliosChecked,r.newAlerts.length];
}
observe("Count unreadable records separately from disabled rules", [await mixed()], [["partial", 1, 1, 0]]);

export async function unchanged() {
  await seed('unreadable','{');await store.runCheck();
  const rows=await getDb().select().from(portfolios);
  return rows.some(row=>row.userId==='unreadable'&&row.payload==='{');
}
observe("Preserve damaged portfolio bytes for diagnosis", [await unchanged()], [true]);

export async function recover(id:string) {
  const ok=await store.savePortfolio(id,book,1);
  return [ok,(await store.runCheck()).newAlerts.length,(await store.runCheck()).newAlerts.length];
}
observe("Recheck repaired rows without replaying prior alerts", [await recover('unreadable')], [[true, 1, 0]]);

export async function unknown() {
  await store.runCheck(async()=>({quote:null,stale:true}));const r=await store.readCheck();
  return [r.status,'invalidPortfolios' in r,'portfoliosChecked' in r];
}
observe("Distinguish a service outage from record validation failure", [await unknown()], [["feed_unavailable", false, false]]);

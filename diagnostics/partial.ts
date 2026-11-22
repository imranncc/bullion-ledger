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

import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import * as store from '../lib/bullion/store.ts';
const instant=(t:string)=>store.runCheck(async()=>({quote:{...prices,goldAt:t,silverAt:t,fetchedAt:t},stale:false}),new Date(t));
const active={...book,rules:{...book.rules,reviewDay:1}};

export async function years() {
  await store.savePortfolio('calendar',active,0);const keys=[];
  for(const t of ['2026-01-01T05:00:00Z','2027-01-01T04:59:59Z','2027-01-01T05:00:00Z'])keys.push((await instant(t)).newAlerts[0].id.slice(-7));
  return keys;
}
observe("Exercise the year boundary before clearing monthly state", [await years()], [["2026-01", "2026-12", "2027-01"]]);

export async function sameMonth() {
  await store.savePortfolio('calendar',{...active,rules:{...active.rules,minimumTradeCad:1}},1);
  const result=await instant('2027-01-18T17:00:00Z');
  return [result.newAlerts.length,(await store.readPortfolio('calendar')).alerts.length];
}
observe("Keep rule edits from duplicating an existing monthly alert", [await sameMonth()], [[0, 3]]);

export async function resume() {
  await store.savePortfolio('paused',{...active,rules:{...active.rules,enabled:false}},0);
  const time='2027-02-15T17:00:00Z';await instant(time);
  await store.savePortfolio('paused',active,1);
  return (await instant(time)).newAlerts.map(a=>a.id);
}
observe("Ensure a paused month can become eligible later", [await resume()], [["paused:2027-02"]]);

export async function specific() {
  await store.acknowledgeAlerts(['paused:2027-02']);
  return (await store.readPendingAlerts()).filter(a=>a.id.endsWith('2027-02')).map(a=>a.id);
}
observe("Avoid cross-user acknowledgment at a shared month boundary", [await specific()], [["calendar:2027-02"]]);

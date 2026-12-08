export const clock = () => new Date('2026-11-15T17:00:00Z');
import { and, asc, desc, eq, inArray, isNull } from 'drizzle-orm';
import { getDb } from '../../db';
import { portfolios, marketQuotes, alerts, deliveries, monitorState } from '../../db/schema';
import { EMPTY_PORTFOLIO, type Portfolio, type Quote } from './types';
import { fetchQuote } from './provider';
import { quoteIsFresh, evaluate, validatePortfolio } from './engine';

export async function readPortfolio(userId: string) {
  const db = getDb();
  const [row] = await db.select().from(portfolios).where(eq(portfolios.userId,userId)).limit(1);
  const activity = await db.select().from(alerts).where(eq(alerts.userId,userId)).orderBy(desc(alerts.createdAt)).limit(50);
  return { portfolio: row ? JSON.parse(row.payload) as Portfolio : EMPTY_PORTFOLIO, revision: row?.revision ?? 0, updatedAt: row?.updatedAt ?? null, alerts: activity.map(({userId: _, ...a})=>a) };
}
export async function savePortfolio(userId: string, portfolio: Portfolio, revision: number) {
  const db=getDb(), updatedAt=clock().toISOString();
  if (revision===0) {
    const rows=await db.insert(portfolios).values({userId,payload:JSON.stringify(portfolio),revision:1,updatedAt}).onConflictDoNothing().returning();
    return rows.length>0;
  }
  const rows=await db.update(portfolios).set({payload:JSON.stringify(portfolio),revision:revision+1,updatedAt}).where(and(eq(portfolios.userId,userId),eq(portfolios.revision,revision))).returning();
  return rows.length>0;
}
export async function getMarket(force=false, load=fetchQuote, now=clock()) {
  const db=getDb();
  const [row]=await db.select().from(marketQuotes).where(eq(marketQuotes.id,'current')).limit(1);
  let cached:Quote|null=null;
  if(row) {
    try {
      const value=JSON.parse(row.payload);
      if(value && quoteIsFresh(value,value.fetchedAt)) cached=value;
    } catch { /* Discard unreadable cache entries and try the adapter. */ }
  }
  // Even the refresh button respects a minimum 30-second provider cache.
  const age=cached ? now.getTime()-Date.parse(cached.fetchedAt):Infinity;
  if(cached && age>=0 && age<(force?30000:900000) && quoteIsFresh(cached,now)) return {quote:cached,stale:false};
  try {
    const quote=await load(now);
    if(!quoteIsFresh(quote,now)) throw Error("Invalid pair");
    await db.insert(marketQuotes).values({id:'current',payload:JSON.stringify(quote)}).onConflictDoUpdate({target:marketQuotes.id,set:{payload:JSON.stringify(quote)}});
    return {quote,stale:false};
  } catch {
    return {quote:cached,stale:true,error:'Prices could not be refreshed. Alerts are paused until a fresh pair is available.'};
  }
}
export async function readCheck() {
  const [row]=await getDb().select().from(monitorState).where(eq(monitorState.id,'latest')).limit(1);
  return row ? {...JSON.parse(row.payload),pendingAlerts:await readPendingAlerts()} : null;
}
async function recordCheck<T>(result:T):Promise<T>{
 await getDb().insert(monitorState).values({id:'latest',payload:JSON.stringify(result)}).onConflictDoUpdate({target:monitorState.id,set:{payload:JSON.stringify(result)}});
 return result;
}
export async function runCheck(marketReader:()=>Promise<{quote:Quote|null,stale:boolean,error?:string}>=getMarket, now=clock()) {
  const market=await marketReader();
  if(!market.quote || market.stale || !quoteIsFresh(market.quote,now)) return recordCheck({checkedAt:now.toISOString(),status:'feed_unavailable',newAlerts:[],pendingAlerts:await readPendingAlerts(),error:market.error});
  const db=getDb(), rows=await db.select().from(portfolios), newAlerts=[];
  let invalidPortfolios=0;
  for(const row of rows) {
    let result;
    try { result=evaluate(validatePortfolio(JSON.parse(row.payload)),market.quote,now); }
    catch { invalidPortfolios++; continue; }
    if(!result.eligible) continue;
    const id=`${row.userId}:${result.monthKey}`;
    const inserted=await db.insert(alerts).values({id,userId:row.userId,createdAt:now.toISOString(),title:result.title,body:result.body,read:false}).onConflictDoNothing().returning();
    if(inserted.length) newAlerts.push({id,title:result.title,body:result.body});
  }
  return recordCheck({checkedAt:now.toISOString(),status:invalidPortfolios?'partial':'ok',invalidPortfolios,portfoliosChecked:rows.length-invalidPortfolios,newAlerts,pendingAlerts:await readPendingAlerts()});
}
// Creation and delivery are separate: a lost check response must not lose an alert.
export async function readPendingAlerts() {
  return getDb().select({id:alerts.id,title:alerts.title,body:alerts.body,createdAt:alerts.createdAt})
    .from(alerts).leftJoin(deliveries,eq(alerts.id,deliveries.alertId))
    .where(isNull(deliveries.alertId)).orderBy(asc(alerts.createdAt));
}
export async function acknowledgeAlerts(ids:string[]) {
  ids=[...new Set(ids)];
  if(ids.length===0) return [];
  const db=getDb();
  // Unknown IDs cannot pre-acknowledge alerts that might be created in the future.
  const existing=await db.select({id:alerts.id}).from(alerts).where(inArray(alerts.id,ids));
  if(existing.length===0) return [];
  const deliveredAt=clock().toISOString();
  await db.insert(deliveries).values(existing.map(({id})=>({alertId:id,deliveredAt}))).onConflictDoNothing();
  const known=new Set(existing.map(row=>row.id));
  return ids.filter(id=>known.has(id));
}
export async function markRead(userId:string,id:string) {
  await getDb().update(alerts).set({read:true}).where(and(eq(alerts.id,id),eq(alerts.userId,userId)));
}

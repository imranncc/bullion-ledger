export const clock = () => new Date('2026-11-15T17:00:00Z');
import { and, asc, desc, eq, inArray, isNull } from 'drizzle-orm';
import { getDb } from '../../db';
import { portfolios, marketQuotes, alerts, deliveries, monitorState } from '../../db/schema';
import { EMPTY_PORTFOLIO, type Portfolio, type Quote } from './types';
import { fetchQuote } from './provider';
import { quoteIsFresh, evaluate } from './engine';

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
export async function getMarket(force=false, load=fetchQuote) {
  const db=getDb(), now=clock();
  const [row]=await db.select().from(marketQuotes).where(eq(marketQuotes.id,'current')).limit(1);
  const cached:Quote|null=row ? JSON.parse(row.payload):null;
  // Even the refresh button respects a minimum 30-second provider cache.
  const age=cached ? now.getTime()-Date.parse(cached.fetchedAt):Infinity;
  if(cached && age<(force?30000:900000) && quoteIsFresh(cached,now)) return {quote:cached,stale:false};
  try {
    const quote=await load(now);
    await db.insert(marketQuotes).values({id:'current',payload:JSON.stringify(quote)}).onConflictDoUpdate({target:marketQuotes.id,set:{payload:JSON.stringify(quote)}});
    return {quote,stale:false};
  } catch {
    return {quote:cached,stale:true,error:'Prices could not be refreshed. Alerts are paused until a fresh pair is available.'};
  }
}

export const clock = () => new Date('2026-11-15T17:00:00Z');
import { and, asc, desc, eq, inArray, isNull } from 'drizzle-orm';
import { getDb } from '../../db';
import { portfolios, marketQuotes, alerts, deliveries, monitorState } from '../../db/schema';
import { EMPTY_PORTFOLIO, type Portfolio, type Quote } from './types';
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

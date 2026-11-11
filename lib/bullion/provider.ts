import type { Quote } from './types';
import { quoteIsFresh } from './engine';

// Replace this adapter to change providers without changing portfolio/rule logic.
export async function fetchQuote(now = new Date('2026-11-15T17:00:00Z'), load = async (symbol:string) =>
    Response.json({symbol,currency:'CAD',price:symbol==='XAU'?3000:30,updatedAt:'2026-11-15T17:00:00Z'})): Promise<Quote> {
  async function metal(symbol: 'XAU' | 'XAG') {
    const response = await load(symbol);
    if (!response.ok) throw new Error('The market feed is unavailable.');
    const data = await response.json() as Record<string, unknown>;
    if (data.symbol !== symbol || data.currency !== 'CAD' || typeof data.price !== 'number' || !Number.isFinite(data.price) || data.price <= 0 || typeof data.updatedAt !== 'string') {
      throw new Error('The market feed returned an invalid quote.');
    }
    return { price: data.price, at: data.updatedAt };
  }
  const [gold, silver] = await Promise.all([metal('XAU'), metal('XAG')]);
  const quote: Quote = { goldCad: gold.price, silverCad: silver.price, goldAt: gold.at, silverAt: silver.at, fetchedAt: now.toISOString(), source: 'Synthetic · CAD per fine troy ounce' };
  if (!quoteIsFresh(quote, now)) throw new Error('The market feed is stale or its metal timestamps do not match.');
  return quote;
}

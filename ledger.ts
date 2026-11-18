import type { Holding, Portfolio } from './lib/bullion/types';
import { validatePortfolio } from './lib/bullion/engine';

export function editLot(portfolio: Portfolio, input: Holding, existing: boolean) {
  const found = portfolio.holdings.some(row => row.id === input.id);
  if (found !== existing) throw Error(existing ? 'This lot was removed. Reload before editing.' : 'Duplicate lot.');
  const holdings = existing ? portfolio.holdings.map(row=>row.id===input.id?input:row) : [...portfolio.holdings,input];
  return validatePortfolio({...portfolio,holdings});
}

export function acquisition(holdings: Holding[]) {
  if (!holdings.length || holdings.some(h=>h.costCad===null)) return null;
  const total=holdings.reduce((sum,h)=>sum+h.costCad!,0);
  return Number.isFinite(total) ? total : null;
}

export function portable(portfolio:Portfolio, exportedAt:Date) {
  const clean=validatePortfolio(portfolio);
  return {app:'Bullion Lab',synthetic:true,exportedAt:exportedAt.toISOString(),currency:'CAD',
    rules:clean.rules,holdings:clean.holdings.map(({notes,...row})=>({...row,notes:''}))};
}

import type { Holding, Portfolio } from './lib/bullion/types';
import { validatePortfolio } from './lib/bullion/engine';

export function editLot(portfolio: Portfolio, input: Holding, existing: boolean) {
  const found = portfolio.holdings.some(row => row.id === input.id);
  if (found !== existing) throw Error(existing ? 'This lot was removed. Reload before editing.' : 'Duplicate lot.');
  const holdings = existing ? portfolio.holdings.map(row=>row.id===input.id?input:row) : [...portfolio.holdings,input];
  return validatePortfolio({...portfolio,holdings});
}

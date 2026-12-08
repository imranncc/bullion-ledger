'use client';

import { editLot, acquisition, portable } from '../ledger';
import { offer, wholeUnits } from '../offer';
import { useCallback, useEffect, useRef, useState, type FormEvent } from 'react';
import { ArrowRight, ArrowRightLeft, ArrowUpRight, Bell, Check, CheckCheck, ChevronRight, CircleHelp, Download, LayoutDashboard, LoaderCircle, Plus, RefreshCw, Settings2, ShieldCheck, Trash2, Wallet, X, Pencil, ExternalLink, CalendarDays, CircleAlert } from 'lucide-react';
import { quoteIsFresh, valuePortfolio } from '../lib/bullion/engine';
import { DEFAULT_RULES, type Holding, type Metal, type Portfolio, type PortfolioResponse, type Quote, type Rules } from '../lib/bullion/types';

type View = 'overview' | 'holdings' | 'rules' | 'calculator' | 'activity';
type MarketResponse = { quote: Quote | null; stale: boolean; error?: string };
type HoldingDraft = { id: string; metal: Metal; name: string; quantity: string; fineOzPerUnit: string; costCad: string; acquiredOn: string; notes: string };
const money = new Intl.NumberFormat('en-CA', { style: 'currency', currency: 'CAD', maximumFractionDigits: 2 });
const ounces = new Intl.NumberFormat('en-CA', { maximumFractionDigits: 4 });
const percent = (value: number) => `${value.toFixed(1)}%`;
const cad = (value: number | null | undefined) => value == null || !Number.isFinite(value) ? '—' : money.format(value);
const nav = [
  { id: 'overview' as const, label: 'Overview', icon: LayoutDashboard },
  { id: 'holdings' as const, label: 'Holdings', icon: Wallet },
  { id: 'rules' as const, label: 'Review rules', icon: Settings2 },
  { id: 'calculator' as const, label: 'Swap calculator', icon: ArrowRightLeft },
  { id: 'activity' as const, label: 'Activity', icon: Bell },
];
const titles: Record<View, [string, string]> = {
  overview: ['Your metals, at a glance.', 'A simple home for your physical gold and silver.'],
  holdings: ['Every ounce, accounted for.', 'Keep a clear inventory of the bars and coins you own.'],
  rules: ['Less watching. More intention.', 'Set the conditions that deserve a closer look.'],
  calculator: ['Know the exchange.', 'Compare an actual offer before you make a move.'],
  activity: ['Only what matters.', 'Your in-app review alerts, collected in one place.'],
};

function TorontoDate() { return new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Toronto', year: 'numeric', month: '2-digit', day: '2-digit' }).format(new Date('2026-11-15T17:00:00Z')); }
function displayTime(value: string) { const date = new Date(value); return Number.isNaN(date.getTime()) ? 'Timestamp unavailable' : new Intl.DateTimeFormat('en-CA', { month: 'short', day: 'numeric', hour: 'numeric', minute: '2-digit', timeZone: 'America/Toronto' }).format(date) + ' ET'; }
function nextReview(day: number) {
  const [year, month] = TorontoDate().split('-').map(Number);
  const date = new Date(Date.UTC(year, month - 1, day, 16));
  return new Intl.DateTimeFormat('en-CA', { month: 'long', day: 'numeric', timeZone: 'America/Toronto' }).format(date);
}
function checkedMarket(result: MarketResponse): MarketResponse { return { ...result, stale: result.stale || !!(result.quote && !quoteIsFresh(result.quote, new Date('2026-11-15T17:00:00Z'))) }; }
function blankHolding(): HoldingDraft { return { id: '', metal: 'gold', name: '', quantity: '1', fineOzPerUnit: '', costCad: '', acquiredOn: '', notes: '' }; }

async function request<T>(url: string, options?: RequestInit): Promise<T> {
  const response = await fetch(url, { cache: 'no-store', ...options, headers: { 'Content-Type': 'application/json', ...options?.headers } });
  const body: unknown = await response.json().catch(() => ({}));
  const details = body && typeof body === 'object' ? body as Record<string, unknown> : {};
  if (!response.ok) {
    const detail = typeof details.error === 'string' ? details.error : typeof details.message === 'string' ? details.message : 'The request could not be completed. Please try again.';
    const error = new Error(detail) as Error & { status?: number }; error.status = response.status; throw error;
  }
  return body as T;
}

function Brand({ compact = false }: { compact?: boolean }) {
  return <div className={`brand ${compact ? 'brand-compact' : ''}`}><span className="brand-mark" aria-hidden="true"><i /><i /></span><span>Bullion<span className="brand-second">Lab<span className="brand-period">.</span></span></span></div>;
}
function MetalIcon({ metal, small = false }: { metal: Metal; small?: boolean }) { return <span className={`metal-icon ${metal} ${small ? 'small' : ''}`} aria-hidden="true"><span>{metal === 'gold' ? 'Au' : 'Ag'}</span></span>; }
function SmallLabel({ children }: { children: React.ReactNode }) { return <p className="eyebrow">{children}</p>; }

export default function Dashboard() {
  const [view, setView] = useState<View>('overview');
  const [data, setData] = useState<PortfolioResponse | null>(null);
  const [market, setMarket] = useState<MarketResponse>({ quote: null, stale: false });
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [checking, setChecking] = useState(false);
  const lastRefresh = useRef(Date.now());
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const [toast, setToast] = useState('');
  const [draft, setDraft] = useState<HoldingDraft | null>(null);
  const [deleteId, setDeleteId] = useState<string | null>(null);
  const [formError, setFormError] = useState('');
  const [rules, setRules] = useState<Rules>({ ...DEFAULT_RULES });
  const dialogRef = useRef<HTMLDialogElement>(null);
  const deleteRef = useRef<HTMLDialogElement>(null);
  const headingRef = useRef<HTMLHeadingElement>(null);
  const [swapMetal, setSwapMetal] = useState<Metal>('gold');
  const [swapQuantity, setSwapQuantity] = useState('');
  const [salePrice, setSalePrice] = useState('');
  const [buyPrice, setBuyPrice] = useState('');
  const [fees, setFees] = useState('0');

  const load = useCallback(async () => {
    setLoading(true); setError('');
    const [portfolioResult, marketResult] = await Promise.allSettled([request<PortfolioResponse>('/api/portfolio'), request<MarketResponse>('/api/market')]);
    if (portfolioResult.status === 'fulfilled') { setData(portfolioResult.value); setRules(portfolioResult.value.portfolio.rules); }
    else setError(portfolioResult.reason instanceof Error ? portfolioResult.reason.message : 'Your holdings could not be loaded.');
    if (marketResult.status === 'fulfilled') setMarket(checkedMarket(marketResult.value));
    else setMarket({ quote: null, stale: false, error: 'Market prices are temporarily unavailable. Your holdings are still saved.' });
    setLoading(false);
  }, []);
  useEffect(() => { void load(); }, [load]);
  useEffect(() => { if (!toast) return; const timer = setTimeout(() => setToast(''), 4500); return () => clearTimeout(timer); }, [toast]);
  useEffect(() => { if (draft && dialogRef.current && !dialogRef.current.open) dialogRef.current.showModal(); }, [draft]);
  useEffect(() => { if (deleteId && deleteRef.current && !deleteRef.current.open) deleteRef.current.showModal(); }, [deleteId]);

  const go = (next: View) => { setView(next); setError(''); window.scrollTo({ top: 0, behavior: 'smooth' }); requestAnimationFrame(() => headingRef.current?.focus({ preventScroll: true })); };
  const holdings = data?.portfolio.holdings ?? [];
  const quote = market.quote;
  const goldOz = holdings.filter(h => h.metal === 'gold').reduce((n, h) => n + h.quantity * h.fineOzPerUnit, 0);
  const silverOz = holdings.filter(h => h.metal === 'silver').reduce((n, h) => n + h.quantity * h.fineOzPerUnit, 0);
  const goldValue = quote ? goldOz * quote.goldCad : null;
  const silverValue = quote ? silverOz * quote.silverCad : null;
  const total = goldValue != null && silverValue != null ? goldValue + silverValue : null;
  const silverPct = total && silverValue != null ? silverValue / total * 100 : null;
  const ratio = quote && quote.silverCad > 0 ? quote.goldCad / quote.silverCad : null;
  const currentRules = data?.portfolio.rules ?? DEFAULT_RULES;
  const totalCost = acquisition(holdings);
  const completeCosts = totalCost !== null;
  const unread = data?.alerts.filter(a => !a.read).length ?? 0;
  const outside = silverPct != null && (silverPct < currentRules.lowerSilverPct || silverPct > currentRules.upperSilverPct);
  const suggestedValue = total != null && silverValue != null ? Math.abs(silverValue - total * currentRules.targetSilverPct / 100) : null;
  const insufficientTrade = suggestedValue != null && suggestedValue < currentRules.minimumTradeCad;
  const windowOpen = Number(TorontoDate().split('-')[2]) >= currentRules.reviewDay;
  const newPurchaseCad = data && quote ? valuePortfolio(data.portfolio, quote).newPurchaseCad : null;
  const savePortfolio = async (portfolio: Portfolio) => {
    if (!data) throw new Error('Wait for your portfolio to load before saving.');
    setSaving(true); setError('');
    try {
      const result = await request<PortfolioResponse>('/api/portfolio', { method: 'PUT', body: JSON.stringify({ portfolio, revision: data.revision }) });
      setData(result); setRules(result.portfolio.rules); return result;
    } catch (err) {
      if ((err as Error & { status?: number }).status === 409) {
        const latest = await request<PortfolioResponse>('/api/portfolio'); setData(latest);
        throw new Error('Your portfolio changed in another window. The latest holdings are loaded. Review your changes and save again.');
      }
      throw err;
    } finally { setSaving(false); }
  };
  const refresh = useCallback(async () => {
    lastRefresh.current = Date.now(); setRefreshing(true);
    try { setMarket(checkedMarket(await request<MarketResponse>('/api/market', { method: 'POST' }))); }
    catch (err) { setMarket(prev => ({ ...prev, stale: !!prev.quote, error: err instanceof Error ? err.message : 'Could not refresh prices.' })); }
    finally { setRefreshing(false); }
  }, []);
  useEffect(() => {
    const onActive = () => { if (document.visibilityState === 'visible' && Date.now() - lastRefresh.current >= 60_000) void refresh(); };
    const timer = setInterval(() => { if (document.visibilityState === 'visible') void refresh(); }, 15 * 60_000);
    document.addEventListener('visibilitychange', onActive); window.addEventListener('focus', onActive);
    return () => { clearInterval(timer); document.removeEventListener('visibilitychange', onActive); window.removeEventListener('focus', onActive); };
  }, [refresh]);
  const checkNow = async () => {
    setChecking(true); setError('');
    try {
      const result = await request<{status: string; newAlerts?: unknown[]; error?: string}>('/api/check', { method: 'POST' });
      setData(await request<PortfolioResponse>('/api/portfolio'));
      setMarket(checkedMarket(await request<MarketResponse>('/api/market')));
      if (result.status === 'partial') setError('One or more saved portfolios could not be checked.');
      else if (result.status === 'feed_unavailable') setError(result.error ?? 'Review paused: fresh market prices are unavailable.');
      else setToast(result.newAlerts?.length ? 'Review complete. A new in-app alert is ready.' : 'Review complete. No new alert created.');
    } catch (err) { setError(err instanceof Error ? err.message : 'Could not complete the review.'); }
    finally { setChecking(false); }
  };
  const openHolding = (holding?: Holding) => {
    setFormError('');
    setDraft(holding ? { ...holding, quantity: String(holding.quantity), fineOzPerUnit: String(holding.fineOzPerUnit), costCad: holding.costCad == null ? '' : String(holding.costCad) } : blankHolding());
  };
  const saveHolding = async (event: FormEvent) => {
    event.preventDefault(); if (!draft || !data) return; setFormError('');
    if (draft.id && !holdings.some(h => h.id === draft.id)) { setFormError('This holding was removed in another window. Close this form and add a new holding if you still own it.'); return; }
    const quantity = Number(draft.quantity), fineOzPerUnit = Number(draft.fineOzPerUnit), costCad = draft.costCad.trim() === '' ? null : Number(draft.costCad);
    if (!draft.name.trim() || !Number.isInteger(quantity) || quantity < 1 || !Number.isFinite(fineOzPerUnit) || fineOzPerUnit <= 0 || (costCad != null && (!Number.isFinite(costCad) || costCad < 0))) { setFormError('Enter a name, a whole-number count, positive fine troy ounces, and a valid optional cost.'); return; }
    const holding: Holding = { id: draft.id || crypto.randomUUID(), metal: draft.metal, name: draft.name.trim(), quantity, fineOzPerUnit, costCad, acquiredOn: draft.acquiredOn, notes: draft.notes.trim() };
    try {
      await savePortfolio(editLot(data.portfolio, holding, Boolean(draft.id))); setDraft(null); setToast(draft.id ? 'Holding updated.' : 'Holding added to your ledger.');
    } catch (err) { setFormError(err instanceof Error ? err.message : 'Could not save this holding.'); }
  };
  const removeHolding = async () => {
    if (!data || !deleteId) return;
    try { await savePortfolio({ ...data.portfolio, holdings: holdings.filter(h => h.id !== deleteId) }); setDeleteId(null); setToast('Holding removed from inventory.'); }
    catch (err) { setFormError(err instanceof Error ? err.message : 'Could not remove this holding.'); }
  };
  const saveRules = async (event: FormEvent) => {
    event.preventDefault(); if (!data) return;
    if (!(rules.lowerSilverPct >= 0 && rules.lowerSilverPct < rules.targetSilverPct && rules.targetSilverPct < rules.upperSilverPct && rules.upperSilverPct <= 100) || !Number.isInteger(rules.reviewDay) || rules.reviewDay < 1 || rules.reviewDay > 28 || rules.minimumTradeCad < 0) { setError('Use 0 ≤ lower band < target < upper band ≤ 100, a review day from 1–28, and a nonnegative minimum trade.'); return; }
    try { await savePortfolio({ ...data.portfolio, rules }); setToast('Review rules saved.'); }
    catch (err) { setError(err instanceof Error ? err.message : 'Could not save rules.'); }
  };
  const readAlert = async (id: string) => {
    try { await request('/api/alerts', { method: 'POST', body: JSON.stringify({ id }) }); setData(await request<PortfolioResponse>('/api/portfolio')); }
    catch (err) { setError(err instanceof Error ? err.message : 'Could not mark this alert as read.'); }
  };
  const exportPortfolio = () => {
    if (!data) return;
    const blob = new Blob([JSON.stringify(portable(data.portfolio,new Date()), null, 2)], { type: 'application/json' });
    const url = URL.createObjectURL(blob); const link = document.createElement('a'); link.href = url; link.download = `synthetic-lab-${TorontoDate()}.json`; link.click(); URL.revokeObjectURL(url); setToast('Exported without notes. Use fictional entries only.');
  };

  const signal = (() => {
    if (!holdings.length) return { title: 'Start with your holdings', text: 'Add your bars and coins to see how your allocation compares with your review bands.', className: '' };
    if (!currentRules.enabled) return { title: 'Your rules are paused', text: 'Choose your target and review bands, then enable in-app review alerts when you are ready.', className: '' };
    if (!quote || market.stale) return { title: 'Waiting for fresh prices', text: 'Review signals are paused until up-to-date market prices are available.', className: '' };
    if (outside && insufficientTrade) return { title: 'Below your trade minimum', text: `Your allocation is outside its band, but the spot-value adjustment of ${cad(suggestedValue)} is below your ${cad(currentRules.minimumTradeCad)} minimum.`, className: '' };
    if (outside) return { title: silverPct! > currentRules.upperSilverPct ? 'Silver is above your review band' : 'Silver is below your review band', text: `Silver is ${percent(silverPct!)} of your spot value. ${windowOpen ? 'Your review window is open.' : `Your review window opens ${nextReview(currentRules.reviewDay)}.`} Compare adding to the smaller allocation before considering an exchange.`, className: 'signal-attention' };
    return { title: 'Within your review bands', text: 'Your current allocation does not trigger a rebalance review. There is no need to check every price move.', className: 'signal-calm' };
  })();

  const parsedSale = Number(salePrice), parsedBuy = Number(buyPrice), parsedQuantity = Number(swapQuantity), parsedFees = fees.trim() ? Number(fees) : NaN;
  const ownedSwapOz = swapMetal === 'gold' ? goldOz : silverOz;
  const {swapValid, proceeds, receivedOz, swappingBeyondHolding} = offer(parsedSale, parsedBuy, parsedQuantity, parsedFees, ownedSwapOz);
  const units = wholeUnits(proceeds, parsedBuy, 1);
  const changedRules = JSON.stringify(rules) !== JSON.stringify(currentRules);

  return <div className="app-shell">
    <a className="skip-link" href="#main-content">Skip to content</a>
    <aside className="sidebar">
      <a href="#overview" className="brand-link" aria-label="Bullion Lab overview" onClick={e => { e.preventDefault(); go('overview'); }}><Brand /></a>
      <div className="workspace-label"><span className="tiny-dot" /> SYNTHETIC LEDGER <span>CAD</span></div>
      <nav className="main-nav" aria-label="Main navigation">{nav.map(item => <button key={item.id} type="button" className={`nav-item ${view === item.id ? 'active' : ''}`} aria-current={view === item.id ? 'page' : undefined} onClick={() => go(item.id)}><item.icon size={18} strokeWidth={1.6} /><span>{item.label}</span>{item.id === 'activity' && unread > 0 && <span className="unread-badge">{unread}</span>}</button>)}</nav>
      <div className="sidebar-bottom"><div className="sidebar-note"><span className="status-ring" /><div><strong>A slower approach.</strong><p>Track what you own.<br />Review what matters.</p></div></div><div className="sidebar-footer"><ShieldCheck size={15} /><span>Local sandbox</span></div><span className="version-label">BULLION LAB · V1</span></div>
    </aside>

    <div className="main-shell">
      <header className="topbar"><div className="mobile-brand"><Brand compact /></div><div className="breadcrumb">My portfolio <ChevronRight size={13} /><span>{nav.find(item => item.id === view)?.label}</span></div><div className="topbar-right"><span className="currency-chip">CAD <span>Canadian dollar</span></span><button className="notification-button" aria-label={`View activity${unread ? `, ${unread} unread alerts` : ''}`} onClick={() => go('activity')}><Bell size={18} />{unread > 0 && <i />}</button><span className="profile-circle" aria-label="Fictional portfolio">BL</span></div></header>
      <main id="main-content">
        <div className="page-heading"><div><SmallLabel>PHYSICAL METALS · FICTIONAL PORTFOLIO</SmallLabel><h1 tabIndex={-1} ref={headingRef}>{titles[view][0]}</h1><p>{titles[view][1]}</p></div><div className="heading-actions">{view === 'activity' && <button className="button primary" disabled={checking || !data} onClick={() => void checkNow()}><RefreshCw size={16} className={checking ? 'spin' : ''} />{checking ? 'Checking…' : 'Check now'}</button>}{view === 'holdings' && <button type="button" className="button secondary compact" onClick={exportPortfolio} disabled={!data}><Download size={16} /> Export</button>}{(view === 'overview' || view === 'holdings') && <button className="button primary" disabled={!data} onClick={() => openHolding()}><Plus size={17} /> Add holding</button>}</div></div>
        {error && <div className="banner error-banner" role="alert"><CircleAlert size={18} /><span>{error}</span>{!data && <button onClick={() => void load()}>Try again</button>}<button aria-label="Dismiss error" className="icon-button" onClick={() => setError('')}><X size={16} /></button></div>}
        {loading ? <div className="loading-state" aria-live="polite"><LoaderCircle className="spin" size={25} /><p>Opening your ledger…</p></div> : <>
          {(view === 'overview' || view === 'holdings') && <>
            <div className="market-strip"><span className="market-label"><span className={`live-dot ${!quote || market.stale ? 'muted' : ''}`} />{quote ? market.stale ? 'Cached spot prices' : 'Synthetic · 15 Nov 2026' : 'Spot prices unavailable'}</span><span className="market-quote"><i className="metal-dot gold" />Gold <strong>{cad(quote?.goldCad)}</strong><small>/ oz</small></span><span className="market-quote"><i className="metal-dot silver" />Silver <strong>{cad(quote?.silverCad)}</strong><small>/ oz</small></span><span className="market-ratio">GSR <strong>{ratio?.toFixed(2) ?? '—'}</strong></span><button className="refresh-button" onClick={() => void refresh()} disabled={refreshing} aria-label="Refresh spot prices"><RefreshCw size={14} className={refreshing ? 'spin' : ''} /><span>Refresh</span></button></div>
            {market.error && <div className="subtle-warning" role="status"><CircleAlert size={14} /><span>{market.error}</span></div>}
          </>}

          {view === 'overview' && <div className="overview-grid">
            <section className="panel value-panel"><div className="panel-top"><SmallLabel>PORTFOLIO SPOT VALUE</SmallLabel><span className="mini-tag">CAD</span></div><div className="portfolio-value">{holdings.length ? cad(total) : <span className="empty-value">$0<span>.00</span></span>}</div><p className="value-caption">{!holdings.length ? 'Your first holding starts the story.' : quote ? `${holdings.length} holding${holdings.length === 1 ? '' : 's'} · valued at ${market.stale ? 'cached' : 'latest'} spot prices` : 'Add market prices to value your holdings.'}</p><div className="value-bottom"><span>Recorded acquisition cost</span><strong>{holdings.length && completeCosts ? cad(totalCost) : '—'}</strong></div>{holdings.length > 0 && !completeCosts && <p className="micro-copy">Add a total cost to each holding for a complete acquisition-cost total.</p>}</section>
            <section className="panel metal-summary"><div className="metal-summary-top"><MetalIcon metal="gold" /><span className="metal-code">Au <span>79</span></span></div><SmallLabel>GOLD HOLDINGS</SmallLabel><h2>{cad(goldValue ?? (goldOz === 0 ? 0 : null))}</h2><div className="metal-summary-foot"><span>{ounces.format(goldOz)} <small>fine troy oz</small></span><span>{silverPct != null ? percent(100 - silverPct) : '—'}</span></div></section>
            <section className="panel metal-summary"><div className="metal-summary-top"><MetalIcon metal="silver" /><span className="metal-code">Ag <span>47</span></span></div><SmallLabel>SILVER HOLDINGS</SmallLabel><h2>{cad(silverValue ?? (silverOz === 0 ? 0 : null))}</h2><div className="metal-summary-foot"><span>{ounces.format(silverOz)} <small>fine troy oz</small></span><span>{silverPct != null ? percent(silverPct) : '—'}</span></div></section>

            <section className="panel allocation-panel"><div className="section-heading"><div><SmallLabel>THE BALANCE</SmallLabel><h2>Your allocation</h2></div><button className="text-button" onClick={() => go('rules')}>Edit rules <ArrowUpRight size={15} /></button></div>
              {silverPct != null ? <><div className="allocation-labels"><div><span className="metal-dot gold" />Gold<strong>{percent(100 - silverPct)}</strong></div><div><span className="metal-dot silver" />Silver<strong>{percent(silverPct)}</strong></div></div><div className="allocation-bar" role="img" aria-label={`Gold ${percent(100 - silverPct)}, silver ${percent(silverPct)}`}><span className="gold-fill" style={{ width: `${100 - silverPct}%` }} /><span className="silver-fill" style={{ width: `${silverPct}%` }} /></div><div className="allocation-target"><span>Silver target <strong>{currentRules.targetSilverPct}%</strong></span><span>Review band <strong>{currentRules.lowerSilverPct}–{currentRules.upperSilverPct}%</strong></span></div><p className="micro-copy">Based on spot value. Actual sale proceeds may differ.</p>{outside && newPurchaseCad != null && quote && !market.stale && <p className="purchase-first">New-money option: about {cad(newPurchaseCad)} in {silverPct! < currentRules.targetSilverPct ? 'silver' : 'gold'} at spot would reach your target. Actual quotes and product sizes will differ.</p>}</> : <div className="allocation-empty"><div className="empty-allocation-bar"><span /><span /></div><p>{holdings.length ? 'Fresh market prices will reveal your gold and silver allocation.' : 'Your gold and silver balance will appear here once you add your holdings.'}</p><span className="target-note">Starter silver target: {currentRules.targetSilverPct}% · editable in Review rules</span></div>}
            </section>
            <section className={`panel review-panel ${signal.className}`}><div className="section-heading"><SmallLabel>MONTHLY REVIEW WINDOW</SmallLabel><CalendarDays size={19} /></div><div className="review-date">{windowOpen ? 'Window open' : nextReview(currentRules.reviewDay)}</div><div className="review-state"><span className={`small-status ${currentRules.enabled ? 'enabled' : ''}`} />{currentRules.enabled ? 'In-app review rules enabled' : 'Review rules paused'}</div><div className="review-divider" /><h3>{signal.title}</h3><p>{signal.text}</p><button className="text-button" onClick={() => go('rules')}>Manage review rules <ArrowRight size={15} /></button></section>

            {!holdings.length ? <section className="panel onboarding-panel"><div className="bullion-illustration" aria-hidden="true"><div className="illustration-line" /><div className="bullion-bar bar-silver"><span>Ag</span><small>FINE SILVER</small></div><div className="bullion-bar bar-gold"><span>Au</span><small>FINE GOLD</small><i /></div></div><div className="onboarding-content"><SmallLabel>BUILD YOUR LEDGER</SmallLabel><h2>Start with what you own.</h2><p>Add a bar or coin, its quantity, and its fine metal weight. We’ll take care of the totals.</p><button className="button primary" disabled={!data} onClick={() => openHolding()}><Plus size={16} /> Add your first holding</button></div><div className="onboarding-steps"><span><i>01</i> Add your gold and silver</span><span><i>02</i> Set your review bands</span><span><i>03</i> Review meaningful changes</span></div></section> : <section className="panel recent-holdings"><div className="section-heading"><div><SmallLabel>IN YOUR LEDGER</SmallLabel><h2>Holdings</h2></div><button className="text-button" onClick={() => go('holdings')}>View all <ArrowRight size={15} /></button></div>{holdings.slice(0, 3).map(h => <div className="mini-holding" key={h.id}><MetalIcon metal={h.metal} small /><div><strong>{h.name}</strong><span>{h.quantity} × {ounces.format(h.fineOzPerUnit)} fine oz</span></div><b>{cad(quote ? h.quantity * h.fineOzPerUnit * (h.metal === 'gold' ? quote.goldCad : quote.silverCad) : null)}</b></div>)}</section>}
            <div className="overview-footnote"><CircleHelp size={15} /><span>Spot value is a reference, not an executable offer. Use your actual buy and sell quotes in the <button onClick={() => go('calculator')}>swap calculator</button>.</span></div>
          </div>}

          {view === 'holdings' && <>
            <div className="holdings-summary"><div><SmallLabel>HOLDINGS</SmallLabel><strong>{holdings.length}</strong></div><div><SmallLabel>GOLD · FINE TROY OZ</SmallLabel><strong>{ounces.format(goldOz)}</strong></div><div><SmallLabel>SILVER · FINE TROY OZ</SmallLabel><strong>{ounces.format(silverOz)}</strong></div><div><SmallLabel>SPOT VALUE · CAD</SmallLabel><strong>{holdings.length ? cad(total) : '$0.00'}</strong></div></div>
            <section className="panel holdings-panel"><div className="section-heading"><h2>Your inventory</h2><span className="mini-tag">{holdings.length} lot{holdings.length === 1 ? '' : 's'}</span></div>{holdings.length === 0 ? <div className="large-empty"><div className="empty-icon"><Wallet size={28} strokeWidth={1.2} /></div><h3>Your ledger is a clean slate.</h3><p>Add each type of bar or coin as a holding.<br />Use the fine metal weight printed on the product or its specification.</p><button className="button primary" disabled={!data} onClick={() => openHolding()}><Plus size={16} /> Add a holding</button></div> : <div className="holdings-table-wrap"><table className="holdings-table"><thead><tr><th>Holding</th><th>Quantity</th><th>Fine troy oz</th><th>Recorded cost</th><th>Spot value</th><th><span className="sr-only">Actions</span></th></tr></thead><tbody>{holdings.map(h => <tr key={h.id}><td><div className="table-metal"><MetalIcon metal={h.metal} small /><div><strong>{h.name}</strong><span>{h.metal} · {ounces.format(h.fineOzPerUnit)} fine oz each</span></div></div></td><td>{h.quantity}</td><td>{ounces.format(h.quantity * h.fineOzPerUnit)}</td><td>{cad(h.costCad)}</td><td className="strong-cell">{cad(quote ? h.quantity * h.fineOzPerUnit * (h.metal === 'gold' ? quote.goldCad : quote.silverCad) : null)}</td><td><div className="row-actions"><button className="icon-button" aria-label={`Edit ${h.name}`} onClick={() => openHolding(h)}><Pencil size={15} /></button><button className="icon-button danger-hover" aria-label={`Remove ${h.name}`} onClick={() => { setFormError(''); setDeleteId(h.id); }}><Trash2 size={15} /></button></div></td></tr>)}</tbody></table></div>}</section><p className="below-note"><CircleHelp size={15} />This is an inventory. Editing or removing a holding does not record a sale, realized gain, or tax transaction.</p>
          </>}

          {view === 'rules' && <form onSubmit={saveRules} className="rules-layout"><section className="panel rules-main"><div className="section-heading"><div><SmallLabel>ALLOCATION, WITH INTENTION</SmallLabel><h2>Your review rules</h2></div><span className="mini-tag">Monthly</span></div><div className="rule-toggle-row"><div><h3>In-app review alerts</h3><p>Flag an allocation outside your bands from your review day onward.</p></div><button type="button" className={`toggle ${rules.enabled ? 'on' : ''}`} role="switch" aria-checked={rules.enabled} aria-label="Enable in-app review alerts" onClick={() => setRules({ ...rules, enabled: !rules.enabled })}><span /></button></div><div className="form-section"><div className="form-section-title"><span>01</span><div><h3>Choose your silver allocation</h3><p>The rest of your portfolio is allocated to gold.</p></div></div><div className="form-grid thirds"><label>Lower review band<div className="input-suffix"><input type="number" required min="0" max="100" step="0.1" value={rules.lowerSilverPct} onChange={e => setRules({ ...rules, lowerSilverPct: Number(e.target.value) })} /><span>%</span></div></label><label>Silver target<div className="input-suffix"><input type="number" required min="0" max="100" step="0.1" value={rules.targetSilverPct} onChange={e => setRules({ ...rules, targetSilverPct: Number(e.target.value) })} /><span>%</span></div></label><label>Upper review band<div className="input-suffix"><input type="number" required min="0" max="100" step="0.1" value={rules.upperSilverPct} onChange={e => setRules({ ...rules, upperSilverPct: Number(e.target.value) })} /><span>%</span></div></label></div><div className="rule-band-visual" aria-hidden="true"><div style={{ left: `${Math.max(0, Math.min(100, rules.lowerSilverPct))}%`, width: `${Math.max(0, Math.min(100, rules.upperSilverPct) - Math.max(0, rules.lowerSilverPct))}%` }} /><span style={{ left: `${Math.max(0, Math.min(100, rules.targetSilverPct))}%` }} /></div><div className="band-scale"><span>0% silver</span><span>100% silver</span></div></div><div className="form-section"><div className="form-section-title"><span>02</span><div><h3>Keep reviews meaningful</h3><p>Open a monthly review window and skip small adjustments.</p></div></div><div className="form-grid"><label>Review window starts<select value={rules.reviewDay} onChange={e => setRules({ ...rules, reviewDay: Number(e.target.value) })}>{Array.from({ length: 28 }, (_, i) => i + 1).map(day => <option key={day} value={day}>Day {day} of each month</option>)}</select><small>Open through month-end, in Toronto time. At most one review alert per month.</small></label><label>Minimum estimated trade<div className="input-prefix"><span>CAD</span><input type="number" required min="0" step="1" value={rules.minimumTradeCad} onChange={e => setRules({ ...rules, minimumTradeCad: Number(e.target.value) })} /></div><small>Spot-value estimate before fees and taxes.</small></label></div></div><div className="form-footer"><span>{changedRules ? 'You have unsaved changes.' : 'Your settings are saved.'}</span><button type="submit" className="button primary" disabled={saving || !data || !changedRules}>{saving ? <LoaderCircle className="spin" size={16} /> : <Check size={16} />} Save rules</button></div></section><aside className="rules-side"><div className="panel rule-explainer"><Settings2 size={23} strokeWidth={1.4} /><h3>A prompt to review.<br />A decision stays yours.</h3><p>These rules watch your silver share of the total gold and silver spot value. A review can mean adding to the smaller allocation, comparing a swap, or simply waiting.</p><div className="explainer-rule" /><SmallLabel>ABOUT THE STARTER SETTINGS</SmallLabel><p>The 10% silver target and 7.5–12.5% bands are editable starting points. They are not a validated optimal strategy or a forecast of returns.</p></div><div className="notification-status"><Bell size={17} /><div><strong>In-app alerts</strong><p>Run checks manually in this session. Direct phone and email delivery are not connected.</p></div></div><div className="ratio-explainer"><SmallLabel>WHERE GSR FITS IN</SmallLabel><p>The gold/silver ratio adds market context. A high or low ratio alone does not predict a profitable swap.</p></div></aside></form>}

          {view === 'calculator' && <div className="calculator-layout"><section className="panel calculator-input"><div className="section-heading"><div><SmallLabel>USE REAL OFFERS</SmallLabel><h2>Plan a swap</h2></div><ArrowRightLeft size={22} strokeWidth={1.4} /></div><p className="section-description">Enter the prices someone will actually pay and sell for—including a private sale or Facebook group offer.</p><div className="direction-buttons"><button type="button" className={swapMetal === 'gold' ? 'selected' : ''} onClick={() => { setSwapMetal('gold'); setSalePrice(''); setBuyPrice(''); }}><i className="metal-dot gold" /> Gold <ArrowRight size={14} /> Silver</button><button type="button" className={swapMetal === 'silver' ? 'selected' : ''} onClick={() => { setSwapMetal('silver'); setSalePrice(''); setBuyPrice(''); }}><i className="metal-dot silver" /> Silver <ArrowRight size={14} /> Gold</button></div><div className="form-grid"><label className="full-width">{swapMetal === 'gold' ? 'Gold' : 'Silver'} to sell<div className="input-suffix"><input inputMode="decimal" type="number" min="0" step="any" placeholder="0.0000" value={swapQuantity} onChange={e => setSwapQuantity(e.target.value)} /><span>fine oz</span></div><small>You have {ounces.format(ownedSwapOz)} fine troy oz recorded.</small></label><label>Sale price you receive<div className="input-prefix"><span>$</span><input inputMode="decimal" type="number" min="0" step="any" placeholder="0.00" value={salePrice} onChange={e => setSalePrice(e.target.value)} /></div><small>CAD per fine troy ounce of {swapMetal}.</small></label><label>Purchase price you pay<div className="input-prefix"><span>$</span><input inputMode="decimal" type="number" min="0" step="any" placeholder="0.00" value={buyPrice} onChange={e => setBuyPrice(e.target.value)} /></div><small>CAD per fine troy ounce of {swapMetal === 'gold' ? 'silver' : 'gold'}.</small></label><label className="full-width">Total transaction costs<div className="input-prefix"><span>CAD</span><input inputMode="decimal" type="number" min="0" step="any" value={fees} onChange={e => setFees(e.target.value)} /></div><small>For example: shipping, travel, and other transaction fees.</small></label></div></section><div className="calculator-results"><section className="panel swap-result"><SmallLabel>YOUR ESTIMATED EXCHANGE</SmallLabel><div className="swap-journey"><div><MetalIcon metal={swapMetal} /><span>You sell</span><strong>{swapValid ? ounces.format(parsedQuantity) : '—'} <small>oz</small></strong></div><ArrowRight size={23} className="swap-arrow" /><div><MetalIcon metal={swapMetal === 'gold' ? 'silver' : 'gold'} /><span>You receive</span><strong>{receivedOz != null ? ounces.format(receivedOz) : '—'} <small>oz</small></strong></div></div><div className="calculation-row"><span>Gross sale proceeds</span><strong>{swapValid ? cad(parsedSale * parsedQuantity) : '—'}</strong></div><div className="calculation-row"><span>Transaction costs</span><strong>{swapValid ? `−${cad(parsedFees)}` : '—'}</strong></div><div className="calculation-row result-total"><span>Available for purchase</span><strong>{cad(proceeds)}</strong></div>{!swapValid && <p className="calculator-hint">Enter a quantity and both quoted prices to see your exchange.</p>}{proceeds != null && proceeds <= 0 && <p className="inline-error">Costs use up all the sale proceeds. Check the amounts.</p>}{units && <p>One-ounce pieces at the entered ask, rounded to cents · {units.pieces} with {cad(units.leftCad)} left</p>}{swappingBeyondHolding && <p className="inline-warning">This is more {swapMetal} than you have recorded. You can still use this as a hypothetical calculation.</p>}</section><div className="calculator-note"><CircleHelp size={18} /><p>This calculates metal received, not profit. Actual bars and coins must fit the quantity; taxes are not included. Your holdings will not change.</p></div><section className="panel ratio-card"><div><SmallLabel>SPOT GOLD / SILVER RATIO</SmallLabel><strong>{ratio?.toFixed(2) ?? '—'}<span> : 1</span></strong></div><p>{ratio != null ? `At spot prices, one ounce of gold equals about ${ratio.toFixed(1)} ounces of silver.` : 'Market prices are needed to calculate the current ratio.'}</p>{market.stale && <span className="inline-warning">Using cached prices.</span>}</section></div></div>}

          {view === 'activity' && <><div className="banner neutral-banner"><Bell size={18} /><span><strong>In-app alerts · manual checks only.</strong> No external delivery.</span></div><section className="panel activity-panel"><div className="section-heading"><h2>Review activity</h2><span className="mini-tag">{unread} unread</span></div>{!data?.alerts.length ? <div className="large-empty"><div className="empty-icon"><Bell size={28} strokeWidth={1.2} /></div><h3>A little less noise.</h3><p>Review alerts will appear here when your saved rules flag a meaningful allocation change.</p><button className="button secondary" onClick={() => go('rules')}>Set up review rules <ArrowRight size={16} /></button></div> : <div className="alert-list">{data.alerts.map(alert => <article className={`alert-item ${alert.read ? 'read' : ''}`} key={alert.id}><div className="alert-icon"><Bell size={18} /></div><div className="alert-content"><div className="alert-title"><h3>{alert.title}</h3>{!alert.read && <span className="new-label">NEW</span>}</div><p>{alert.body}</p><time dateTime={alert.createdAt}>{displayTime(alert.createdAt)}</time></div>{alert.read ? <span className="read-status"><CheckCheck size={16} /><span>Read</span></span> : <button className="text-button" onClick={() => void readAlert(alert.id)}>Mark read <Check size={15} /></button>}</article>)}</div>}</section></>}
        </>}
        <footer className="page-footer"><span>Bullion Lab<span className="footer-dot">.</span><span className="footer-divider">/</span>Keep perspective.</span><div>{quote ? <><span title={`Gold: ${displayTime(quote.goldAt)} · Silver: ${displayTime(quote.silverAt)}`}>Fetched {displayTime(quote.fetchedAt)}</span><span>Synthetic · 2026-11-15 UTC</span></> : <span>All values in CAD · Fine troy ounces</span>}</div></footer>
      </main>
    </div>

    {toast && <div className="toast" role="status"><Check size={17} /><span>{toast}</span></div>}
    {draft && <dialog ref={dialogRef} className="modal" aria-labelledby="holding-modal-title" onCancel={() => setDraft(null)}><div className="modal-header"><div><SmallLabel>YOUR PHYSICAL INVENTORY</SmallLabel><h2 id="holding-modal-title">{draft.id ? 'Edit holding' : 'Add a holding'}</h2></div><button type="button" className="icon-button" aria-label="Close holding form" onClick={() => setDraft(null)} disabled={saving}><X size={21} /></button></div><form onSubmit={saveHolding}><div className="modal-body"><div className="metal-picker" role="group" aria-label="Metal">{(['gold', 'silver'] as const).map(metal => <button type="button" key={metal} className={draft.metal === metal ? 'selected' : ''} onClick={() => setDraft({ ...draft, metal })}><MetalIcon metal={metal} small /><span>{metal === 'gold' ? 'Gold' : 'Silver'}</span>{draft.metal === metal && <Check size={15} />}</button>)}</div><div className="form-grid"><label className="full-width">Name<input required maxLength={120} autoFocus placeholder="e.g. 1 oz Canadian Maple Leaf" value={draft.name} onChange={e => setDraft({ ...draft, name: e.target.value })} /></label><label>Number of bars or coins<input required type="number" min="1" max="100000" step="1" value={draft.quantity} onChange={e => setDraft({ ...draft, quantity: e.target.value })} /></label><label>Fine troy oz per item<input required type="number" min="0.000001" max="10000" step="any" placeholder="e.g. 1" value={draft.fineOzPerUnit} onChange={e => setDraft({ ...draft, fineOzPerUnit: e.target.value })} /></label><div className="field-note full-width"><CircleHelp size={16} /><p>Use fine metal content, not gross product weight. One fine troy ounce = 31.1034768 grams of pure metal.</p></div><label>Total acquisition cost <span className="optional">optional</span><div className="input-prefix"><span>CAD</span><input type="number" min="0" step="0.01" placeholder="0.00" value={draft.costCad} onChange={e => setDraft({ ...draft, costCad: e.target.value })} /></div><small>Total for all items in this holding.</small></label><label>Acquired on <span className="optional">optional</span><input type="date" value={draft.acquiredOn} onChange={e => setDraft({ ...draft, acquiredOn: e.target.value })} /></label><label className="full-width">Notes <span className="optional">optional</span><textarea maxLength={2000} rows={2} placeholder="Product details or notes for yourself" value={draft.notes} onChange={e => setDraft({ ...draft, notes: e.target.value })} /></label></div>{draft.id && <p className="inline-warning">Changing the count updates inventory only. It does not record a sale or tax transaction.</p>}{formError && <p className="inline-error" role="alert">{formError}</p>}</div><div className="modal-footer"><button type="button" className="button secondary" disabled={saving} onClick={() => setDraft(null)}>Cancel</button><button type="submit" className="button primary" disabled={saving}>{saving ? <LoaderCircle className="spin" size={16} /> : <Check size={16} />}{draft.id ? 'Save changes' : 'Add holding'}</button></div></form></dialog>}
    {deleteId && <dialog ref={deleteRef} className="modal small-modal" aria-labelledby="delete-modal-title" onCancel={() => setDeleteId(null)}><div className="modal-header"><h2 id="delete-modal-title">Remove this holding?</h2><button className="icon-button" aria-label="Cancel removal" disabled={saving} onClick={() => setDeleteId(null)}><X size={20} /></button></div><div className="modal-body"><p><strong>{holdings.find(h => h.id === deleteId)?.name}</strong> will be removed from your inventory. This does not record a sale or realized gain.</p>{formError && <p className="inline-error" role="alert">{formError}</p>}</div><div className="modal-footer"><button className="button secondary" disabled={saving} onClick={() => setDeleteId(null)}>Keep holding</button><button className="button danger" disabled={saving} onClick={() => void removeHolding()}>{saving ? <LoaderCircle className="spin" size={16} /> : <Trash2 size={16} />} Remove holding</button></div></dialog>}
  </div>;
}

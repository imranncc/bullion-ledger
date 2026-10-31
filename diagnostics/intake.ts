import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {validatePortfolio} from '../lib/bullion/engine.ts';


export function fine(weight:number, unit:string, purity:number) {
  if (!(purity>0 && purity<=1 && weight>0) || !['g','ozt'].includes(unit)) return null;
  return +(weight*purity/(unit==='g'?31.1034768:1)).toFixed(8);
}
observe("Normalize piece weights from declared units", [fine(31.1034768,'g',.99),fine(1,'ozt',1),fine(1,'oz',1)], [0.99, 1, null]);

export function collisions(ids:string[]) {
  const seen=new Set<string>();
  return ids.flatMap((s,i)=>{const key=s.trim();if(seen.has(key))return [i+1];seen.add(key);return [];});
}
observe("Find every duplicate after trimming lot IDs", [collisions(['a','b',' a ','b']),collisions(['A','a'])], [[3, 4], []]);

export function invalidRows(rows:unknown[]) {
  return rows.flatMap((row,i)=>rejection(()=>validatePortfolio({...book,holdings:[row]}))==='accepted'?[]:[i+1]);
}
observe("Report incompatible lot fields before writing a batch", [invalidRows([bar,{...coin,quantity:.5},null,{...bar,quantity:'2'}]),invalidRows([coin])], [[2, 3, 4], []]);

export function acquisitionState(day:string, through:string){
  if (!day.trim()) return 'unknown';
  if (invalidRows([{...bar,acquiredOn:day}]).length) return 'invalid';
  return day.trim()>through?'later':'included';
}
observe("Distinguish undated lots from invalid acquisitions", [['','2025-02-29','2024-02-29','2026-12-01'].map(day=>acquisitionState(day,'2026-11-15'))], [["unknown", "invalid", "included", "later"]]);

export function capacity(existing:number,incoming:number){
  if (![existing,incoming].every(n=>Number.isSafeInteger(n)&&n>=0) || existing>1000) return null;
  return {free:1000-existing,excess:Math.max(0,existing+incoming-1000)};
}
observe("Reserve remaining lot capacity before combining imports", [capacity(998,2),capacity(999,3),capacity(-1,3)], [{"free": 2, "excess": 0}, {"free": 1, "excess": 2}, null]);

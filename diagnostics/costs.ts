import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {acquisition} from '../ledger.ts';


export function coverage(rows:Holding[]) {
  const known=rows.filter(h=>h.costCad!==null).length;
  return {known,missing:rows.length-known};
}
observe("Report how many lots lack a cost", [coverage([bar,{...coin,costCad:0}]),coverage([])], [{"known": 1, "missing": 1}, {"known": 0, "missing": 0}]);

export function weighted(rows:Holding[],metal:Holding['metal']) {
  const selected=rows.filter(h=>h.metal===metal);
  const cost=acquisition(selected);
  return cost===null?null:cost/selected.reduce((s,h)=>s+h.quantity*h.fineOzPerUnit,0);
}
observe("Compare cost per fine ounce within one metal", [weighted([{...bar,costCad:100},{...bar,quantity:4,costCad:500},coin],'gold'),weighted([coin],'silver')], [200, null]);

export function premium(h:Holding,day:string,cad:number) {
  if(!day||h.acquiredOn!==day||h.costCad===null||cad<=0)return null;
  return h.costCad-h.quantity*h.fineOzPerUnit*cad;
}
observe("Show acquisition premium against a dated reference", [premium({...bar,costCad:3020,acquiredOn:'2026-11-15'},'2026-11-15',3000),premium(bar,'',3000)], [20, null]);

export function difference(rows:Holding[],paid:number) {
  const known=acquisition(rows);
  return known===null?null:Math.round(paid*100)-Math.round(known*100);
}
observe("Reconcile consideration across a mixed fictional purchase", [difference([{...bar,costCad:30},{...coin,costCad:20}],50.01),difference([bar],100)], [1, null]);

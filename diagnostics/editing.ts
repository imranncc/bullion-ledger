import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {editLot} from '../ledger.ts';


export function conflict(base:number,draft:number,current:number) {
  if(current===draft)return 'same';
  if(current===base)return 'apply';
  return draft===base?'reload':'resolve';
}
observe("Classify simultaneous changes to one lot", [conflict(2,3,4),conflict(2,3,2),conflict(2,2,4),conflict(2,3,3)], ["resolve", "apply", "reload", "same"]);

export function overlap(base:Holding,a:Holding,b:Holding) {
  return (Object.keys(base) as (keyof Holding)[]).filter(k=>a[k]!==base[k]&&b[k]!==base[k]&&a[k]!==b[k]);
}
observe("List overlapping fields in two independent edits", [overlap(bar,{...bar,quantity:3},{...bar,quantity:4}),overlap(bar,{...bar,quantity:3},{...bar,name:'sample'})], [["quantity"], []]);

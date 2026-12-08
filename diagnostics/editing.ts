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

import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import * as store from '../lib/bullion/store.ts';


export function chunks(ids:string[]) {
  const unique=[...new Set(ids)],groups:string[][]=[];
  for(let i=0;i<unique.length;i+=50)groups.push(unique.slice(i,i+50));return groups;
}
observe("Split unique receipt IDs at the request limit", [chunks([...Array.from({length:51},(_,i)=>String(i)),'0']).map(x=>x.length),chunks([])], [[50, 1], []]);

export function diff(sent:string[],accepted:string[]) {
  const a=new Set(sent),b=new Set(accepted);
  return {missing:[...a].filter(x=>!b.has(x)),extra:[...b].filter(x=>!a.has(x))};
}
observe("Reconcile partial responses against requested IDs", [diff(['a','b','b'],['a','c'])], [{"missing": ["b"], "extra": ["c"]}]);

export function confirmed(rows:[string,string][]) {
  return [...new Set(rows.filter(r=>r[1]==='accepted').map(r=>r[0]))];
}
observe("Refuse to acknowledge an unconfirmed delivery attempt", [confirmed([['a','timeout'],['b','accepted'],['c','failed'],['b','accepted']])], [["b"]]);

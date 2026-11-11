import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {quoteIsFresh} from '../lib/bullion/engine.ts';


export function expired(q:Quote,now:number){
 return (['goldAt','silverAt','fetchedAt'] as const).filter(k=>!Number.isFinite(Date.parse(q[k]))||now-Date.parse(q[k])>86400000);
}
observe("Identify which quote clocks have expired", [expired({...prices,goldAt:'invalid',silverAt:'2026-11-13T12:00Z'},Date.parse(stamp)),expired(prices,Date.parse(stamp))], [["goldAt", "silverAt"], []]);

export function lifetime(q:Quote,now:number){
 if(!quoteIsFresh(q,now))return null;
 return Math.min(...[q.goldAt,q.silverAt,q.fetchedAt].map(Date.parse))+86400000-now;
}
observe("Show how long the paired quote can still be used", [lifetime({...prices,silverAt:'2026-11-15T16:50:00Z'},Date.parse(stamp)),lifetime(prices,Date.parse(stamp)+86400001)], [85800000, null]);

export function lag(q:Quote){
 const gap=Date.parse(q.goldAt)-Date.parse(q.silverAt);
 return Number.isFinite(gap)?[gap>0?'silver':gap<0?'gold':'neither',Math.abs(gap)/1000]:null;
}
observe("Explain skew without losing which metal lagged", [lag(prices),lag({...prices,goldAt:'2026-11-15T16:44:59Z'}),lag({...prices,silverAt:'bad'})], [["neither", 0], ["gold", 901], null]);

export function newest(rows:Quote[],now:string){
 return rows.filter(q=>quoteIsFresh(q,now)).sort((a,b)=>Date.parse(b.fetchedAt)-Date.parse(a.fetchedAt))[0]?.source??null;
}
observe("Select a complete pair without mixing responses", [newest([prices,{...prices,source:'partial',silverCad:0,fetchedAt:'2026-11-15T17:01:00Z'}],stamp),newest([],stamp)], ["Synthetic", null]);

import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {evaluate} from '../lib/bullion/engine.ts';
const at=(time:string)=>({...prices,goldAt:time,silverAt:time,fetchedAt:time});

export function firstCheck(p:Portfolio,times:string[]){
 return [...times].sort((a,b)=>Date.parse(a)-Date.parse(b)).find(t=>evaluate(p,at(t),t).eligible)??null;
}
observe("Trace the first eligible check after a missed review day", [firstCheck(book,['2026-11-18T17:00:00Z','2026-11-13T17:00:00Z']),firstCheck(book,[])], ["2026-11-18T17:00:00Z", null]);

export function attempts(times:string[]){
 const counts:Record<string,number>={};
 for(const t of times){const r=evaluate({...book,rules:{...book.rules,reviewDay:1}},at(t),t);if(r.eligible)counts[r.monthKey]=(counts[r.monthKey]??0)+1;}
 return counts;
}
observe("Partition review attempts by Toronto calendar month", [attempts(['2026-12-01T03:00:00Z','2026-12-01T04:59:59Z','2026-12-01T05:00:00Z']),attempts(['bad'])], [{"2026-11": 2, "2026-12": 1}, {}]);

export function gateOrder(p:Portfolio){
 const stale={...prices,goldCad:0};
 return [p,{...p,holdings:[]},{...p,rules:{...p.rules,enabled:false}}].map(x=>evaluate(x,stale,stamp).reason);
}
observe("Explain the first blocking rule as settings change", [gateOrder(book)], [["stale-quote", "empty", "disabled"]]);

export function cutoff(minimumTradeCad:number){
 const p={...book,rules:{...book.rules,minimumTradeCad}};
 return evaluate(p,prices,stamp).reason;
}
observe("Compare a minimum against unrounded exchange value", [[299.99,300,300.01].map(cutoff)], [["review", "review", "below-minimum"]]);

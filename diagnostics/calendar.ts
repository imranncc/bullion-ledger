import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {evaluate} from '../lib/bullion/engine.ts';
const at=(time:string)=>({...prices,goldAt:time,silverAt:time,fetchedAt:time});

export function firstCheck(p:Portfolio,times:string[]){
 return [...times].sort((a,b)=>Date.parse(a)-Date.parse(b)).find(t=>evaluate(p,at(t),t).eligible)??null;
}
observe("Trace the first eligible check after a missed review day", [firstCheck(book,['2026-11-18T17:00:00Z','2026-11-13T17:00:00Z']),firstCheck(book,[])], ["2026-11-18T17:00:00Z", null]);

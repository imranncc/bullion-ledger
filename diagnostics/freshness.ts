import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {quoteIsFresh} from '../lib/bullion/engine.ts';


export function expired(q:Quote,now:number){
 return (['goldAt','silverAt','fetchedAt'] as const).filter(k=>!Number.isFinite(Date.parse(q[k]))||now-Date.parse(q[k])>86400000);
}
observe("Identify which quote clocks have expired", [expired({...prices,goldAt:'invalid',silverAt:'2026-11-13T12:00Z'},Date.parse(stamp)),expired(prices,Date.parse(stamp))], [["goldAt", "silverAt"], []]);

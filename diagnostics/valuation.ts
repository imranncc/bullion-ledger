import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {valuePortfolio} from '../lib/bullion/engine.ts';


export function reconcile(p:Portfolio,q:Quote){
 const parts=p.holdings.map(h=>valuePortfolio({...p,holdings:[h]},q).totalCad);
 return [parts,Math.round(100*(parts.reduce((s,x)=>s+x,0)-valuePortfolio(p,q).totalCad))];
}
observe("Reconcile each metal against its constituent lots", [reconcile({...book,holdings:[bar,coin]},prices),reconcile({...book,holdings:[]},prices)], [[[3000, 300], 0], [[], 0]]);

export function bridge(start:Portfolio,end:Portfolio,a:Quote,b:Quote){
 const same=valuePortfolio(start,b).totalCad;
 return {price:same-valuePortfolio(start,a).totalCad,lots:valuePortfolio(end,b).totalCad-same};
}
observe("Separate quote movement from inventory changes", [bridge(book,{...book,holdings:[bar,coin]},prices,{...prices,goldCad:3100}),bridge(book,book,prices,prices)], [{"price": 100, "lots": 300}, {"price": 0, "lots": 0}]);

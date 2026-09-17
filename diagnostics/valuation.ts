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

export function afterCash(p:Portfolio,amount:number){
 const v=valuePortfolio(p,prices);
 if(!v.totalCad || amount<0)return null;
 return +((v.silverCad+(v.silverPct<p.rules.targetSilverPct?amount:0))*100/(v.totalCad+amount)).toFixed(3);
}
observe("Explain the effect of adding cash to either side", [afterCash(book,300),afterCash(book,valuePortfolio(book,prices).newPurchaseCad),afterCash({...book,holdings:[coin]},2700)], [9.091, 10, 10]);

export function shock(p:Portfolio,g:number,s:number){
 const v=valuePortfolio(p,{...prices,goldCad:prices.goldCad*g,silverCad:prices.silverCad*s});
 return [v.totalCad,v.drift];
}
observe("Measure the allocation effect of independent price shocks", [shock({...book,holdings:[bar,coin]},2,2),shock({...book,holdings:[bar,coin]},1,2)], [[6600, "inside"], [3600, "high"]]);

export function displayed(values:number[]){
 return [values.reduce((sum,x)=>sum+Math.round(100*x),0),Math.round(values.reduce((a,b)=>a+b,0)*100)];
}
observe("Attribute display rounding differences to the correct level", [displayed([.004,.004,.004]),displayed([1,2])], [[0, 1], [300, 300]]);

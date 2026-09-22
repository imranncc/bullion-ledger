import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {fetchQuote} from '../lib/bullion/provider.ts';
const response=(symbol:string)=>({symbol,price:symbol==='XAU'?3000:30,currency:'CAD',updatedAt:stamp});

export async function transport(status:number){
 try{await fetchQuote(new Date(stamp),async s=>Response.json(response(s),{status}));return 'accepted';}catch(e){return (e as Error).message;}
}
observe("Distinguish transport failure from an invalid quote", [await transport(200),await transport(503)], ["accepted", "The market feed is unavailable."]);

export async function swapped(wrong:string){
 const symbols:string[]=[];
 const p=fetchQuote(new Date(stamp),async s=>{symbols.push(s);return Response.json(response(s===wrong?'other':s));});
 return [await p.then(()=>true,()=>false),symbols.sort()];
}
observe("Ensure both symbol requests are validated independently", [await swapped('XAG'),await swapped('none')], [[false, ["XAG", "XAU"]], [true, ["XAG", "XAU"]]]);

export function currencyState(left:string,right:string){
 if(left!==right)return 'mixed';
 return left==='CAD'?'ledger':left==='USD'?'research':'unsupported';
}
observe("Expose mixed currencies before computing a ratio", [currencyState('CAD','USD'),currencyState('USD','USD'),currencyState('CAD','CAD')], ["mixed", "research", "ledger"]);

export async function delays(minutes:number){
 const pair=await fetchQuote(new Date(stamp),async s=>Response.json({...response(s),updatedAt:new Date(Date.parse(stamp)-(s==='XAG'?minutes*60000:0)).toISOString()}));
 return [pair.goldAt===pair.fetchedAt,Date.parse(pair.fetchedAt)-Date.parse(pair.silverAt)];
}
observe("Preserve observation times when a fetch completes later", [await delays(10),await delays(0)], [[true, 600000], [true, 0]]);

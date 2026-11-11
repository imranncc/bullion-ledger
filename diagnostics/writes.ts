import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {savePortfolio, readPortfolio} from '../lib/bullion/store.ts';
import {PUT} from '../app/api/portfolio/route.ts';
import {apiError} from '../lib/bullion/http.ts';
const write=(raw:string)=>PUT(new Request('http://localhost/api/portfolio',{method:'PUT',body:raw}));

export async function race(id:string){
 const flags=await Promise.all([bar,coin].map(h=>savePortfolio(id,{...book,holdings:[h]},0)));
 const row=await readPortfolio(id);return [flags.filter(Boolean).length,row.revision,row.portfolio.holdings.length];
}
observe("Prove one winner when two tabs create the first revision", [await race('initial')], [[1, 1, 1]]);

export async function restore(id:string){
 const start=await readPortfolio(id);await savePortfolio(id,book,start.revision);
 const stale=await savePortfolio(id,start.portfolio,start.revision);
 const fresh=await savePortfolio(id,start.portfolio,(await readPortfolio(id)).revision);
 return [stale,fresh,(await readPortfolio(id)).portfolio.holdings.length];
}
observe("Restore the original empty inventory with a fresh revision", [await restore('restore')], [[false, true, 0]]);

export async function malformed(size:number){
 const response=await write('x'.repeat(size));
 return [response.status,(await readPortfolio('fixture')).revision];
}
observe("Separate malformed JSON from an oversized write", [await malformed(200000),await malformed(200001)], [[400, 0], [413, 0]]);

export async function isolate(a:string,b:string){
 for(const id of [a,b])await savePortfolio(id,book,0);
 await savePortfolio(a,{...book,holdings:[coin]},1);
 return Promise.all([a,b].map(async id=>(await readPortfolio(id)).portfolio.holdings[0].metal));
}
observe("Check revision isolation across synthetic owners", [await isolate('left','right')], [["silver", "gold"]]);

export async function exposed(error:unknown){
 const response=apiError(error);return [response.status,(await response.text()).includes('internal-canary')];
}
observe("Check that storage errors omit internal details", [await exposed(Error('internal-canary')),await exposed(new Response('invalid',{status:400}))], [[500, false], [400, false]]);

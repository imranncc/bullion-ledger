import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {start} from '../server.ts';
import type {AddressInfo} from 'node:net';
async function session(probe:(url:string)=>Promise<unknown>){
 const s=await start();try{return await probe('http://127.0.0.1:'+(s.address() as AddressInfo).port);}finally{s.close();}
}

export async function routes(url:string){
 const get=async (path:string,method='GET')=>(await fetch(url+path,{method,headers:{origin:url}})).status;
 return [await get('/api/check'),await get('/api/constructor'),await get('/api/market','DELETE')];
}
observe("Reject undeclared routes and inherited handler names", [await session(routes)], [[200, 404, 404]]);

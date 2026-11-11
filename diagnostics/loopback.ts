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

export async function origins(url:string){
 const send=async (o:string)=>(await fetch(url+'/api/market',{method:'POST',headers:o?{origin:o}:{}})).status;
 return [await send(url),await send('http://127.0.0.1:1'),await send('')];
}
observe("Verify browser writes require the exact loopback origin", [await session(origins)], [[200, 403, 403]]);

export async function caching(url:string){
 return Promise.all(['/','/api/portfolio','/api/check'].map(async path=>(await fetch(url+path)).headers.get('cache-control')));
}
observe("Prevent cached responses from surviving a sandbox session", [await session(caching)], [["no-store", "no-store", "no-store"]]);

export async function frames(url:string){
 const header=(await fetch(url)).headers.get('content-security-policy')??'';
 return header.split(';').map(item=>item.trim()).includes("frame-ancestors 'none'");
}
observe("Check the frame boundary on the served dashboard", [await session(frames)], [true]);

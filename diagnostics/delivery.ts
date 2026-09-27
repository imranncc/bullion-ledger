import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import * as store from '../lib/bullion/store.ts';
import {POST as ack} from '../app/api/check/ack/route.ts';


export function agrees(a:{checkedAt:string,status:string,newAlerts:{id:string}[]},b:typeof a){
 return a.checkedAt===b.checkedAt && a.status===b.status && a.newAlerts.map(x=>x.id).sort().join(',')===b.newAlerts.map(x=>x.id).sort().join(',');
}
observe("Reconcile check readback with the persisted result", [agrees(await store.runCheck(),await store.readCheck()),agrees(await store.runCheck(),{...await store.readCheck(),status:'other'})], [true, false]);

export function checkState(result:null|{status:string,portfoliosChecked?:number}){
 if(!result)return 'never';
 return result.status==='ok'?String(result.portfoliosChecked):result.status;
}
observe("Distinguish a missing check from a completed empty run", [checkState(null),checkState({status:'ok',portfoliosChecked:0}),checkState({status:'feed_unavailable'})], ["never", "0", "feed_unavailable"]);

export async function outage(id:string){
 await store.savePortfolio(id,book,0);const first=await store.runCheck();
 const failed=await store.runCheck(async()=>({quote:null,stale:true}));
 return [first.pendingAlerts.length,failed.newAlerts.length,(await store.readCheck()).pendingAlerts.length];
}
observe("Retain undelivered alerts during a feed outage", [await outage('retry')], [[1, 0, 1]]);

export function pendingClass(read:boolean,pending:boolean){
 return [read?'seen':'unseen',pending?'pending':'acknowledged'];
}
observe("Separate queue membership from inbox visibility", [pendingClass(true,true),pendingClass(false,false)], [["seen", "pending"], ["unseen", "acknowledged"]]);

export async function ackStatus(ids:unknown[]){
 const before=(await store.readPendingAlerts()).length;
 const res=await ack(new Request('http://localhost',{method:'POST',body:JSON.stringify({ids})}));
 return [res.status,(await store.readPendingAlerts()).length-before];
}
observe("Reject malformed delivery batches without partial acceptance", [await ackStatus(['retry:2026-11',' ']),await ackStatus([])], [[400, 0], [200, 0]]);

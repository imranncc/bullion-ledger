import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {offer} from '../offer.ts';


export function netBid(bid:number,quantity:number,fee:number){
 const v=offer(bid,1,quantity,fee,quantity);return v.receivedOz===null?null:v.receivedOz/quantity;
}
observe("Quote the effective price after fixed transaction fees", [netBid(100,2,10),netBid(100,1,10),netBid(100,1,100)], [95, 90, null]);

export function compare(a:[number,number,number],b:typeof a,sold:number){
 const oz=(q:typeof a)=>offer(q[0],q[1],sold,q[2],sold).receivedOz;
 const x=oz(a),y=oz(b);return x===null||y===null?null:Math.sign(x-y);
}
observe("Compare two offers on the same sold quantity", [compare([3000,40,0],[2900,32,20],1),compare([100,10,0],[120,12,0],1)], [-1, 0]);

export function shortage(want:number,have:number){
 return want>0 && have>=0?Math.max(0,want-have):null;
}
observe("Separate an illustrative swap from available inventory", [shortage(2,.5),shortage(.5,2),shortage(-1,2)], [1.5, 0, null]);

export function feeRoom(bid:number,ask:number,sold:number,want:number){
 if(![bid,ask,sold,want].every(x=>Number.isFinite(x)&&x>0))return null;
 const room=bid*sold-ask*want;return room>=0?room:null;
}
observe("Expose the fee ceiling for a specified received amount", [feeRoom(2900,32,1,90),feeRoom(2900,32,1,91)], [20, null]);

import {observe} from './observe.ts';
import {stamp,prices,bar,coin,book,rejection} from './fixtures.ts';
import type {Holding,Quote,Portfolio} from '../lib/bullion/types.ts';
import {offer} from '../offer.ts';


export function netBid(bid:number,quantity:number,fee:number){
 const v=offer(bid,1,quantity,fee,quantity);return v.receivedOz===null?null:v.receivedOz/quantity;
}
observe("Quote the effective price after fixed transaction fees", [netBid(100,2,10),netBid(100,1,10),netBid(100,1,100)], [95, 90, null]);

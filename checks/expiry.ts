import assert from 'node:assert/strict';
import {clock,getMarket} from '../lib/bullion/store';
const q=(await getMarket()).quote!;
const fail=async()=>{throw Error('unavailable')};
for (const [force,ms,stale] of [[true,29999,false],[true,30000,true],[false,899999,false],[false,900000,true],[false,-1000,true]] as const){
  const result=await getMarket(force,fail,new Date(+clock()+ms));
  assert.equal(result.stale,stale);
  assert.deepEqual(result.quote,q);
}

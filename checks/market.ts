import assert from 'node:assert/strict';
import {fetchQuote} from '../lib/bullion/provider';
import {getMarket,clock} from '../lib/bullion/store';
import {GET,POST} from '../app/api/market/route';
for(const change of [{currency:'USD'},{symbol:'bad'},{price:0},{updatedAt:'2026-11-14T10:00:00Z'}]){
  await assert.rejects(fetchQuote(clock(),async symbol=>Response.json({symbol,currency:'CAD',price:30,updatedAt:clock().toISOString(),...change})));
}
const fail=async()=>{throw Error('offline')};
assert.equal((await getMarket(false,fail)).stale,true);
assert.equal((await (await GET()).json()).quote.goldCad,3000);
assert.equal((await getMarket(true,fail)).stale,false);
assert.equal((await POST(new Request('http://localhost'))).status,200);

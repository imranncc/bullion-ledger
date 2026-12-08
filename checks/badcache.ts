import assert from 'node:assert/strict';
import {getDb} from '../db';
import {marketQuotes} from '../db/schema';
import {getMarket} from '../lib/bullion/store';
await getDb().insert(marketQuotes).values({id:'current',payload:'{'});
const cold=await getMarket(false,async()=>{throw Error('offline')});
assert.equal(cold.quote,null);assert.ok(cold.stale);
assert.equal((await getMarket()).quote!.silverCad,30);

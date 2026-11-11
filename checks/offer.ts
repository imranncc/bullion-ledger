import assert from 'node:assert/strict';
import {offer} from '../offer';
assert.equal(offer(2900,32,1,20,1).receivedOz,90);
assert.equal(offer(2900,32,1,2900,1).receivedOz,null);
assert.equal(offer(2900,32,2,0,1).swappingBeyondHolding,true);
assert.equal(offer(2900,0,1,0,1).swapValid,false);

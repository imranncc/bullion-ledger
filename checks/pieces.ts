import assert from 'node:assert/strict';
import {offer,wholeUnits} from '../offer';
assert.deepEqual(wholeUnits(100,32,1),{pieces:3,leftCad:4});
assert.deepEqual(wholeUnits(.3,.1,1),{pieces:3,leftCad:0});
assert.equal(wholeUnits(100,0,1),null);
assert.ok(!offer(1e308,1,10,0,1).swapValid);

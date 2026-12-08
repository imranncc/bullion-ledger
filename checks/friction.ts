import assert from 'node:assert/strict';
import {roundTrip} from '../offer';
assert.deepEqual(roundTrip(1,3000,30,30,3000,0),{returned:1,changeOz:0});
assert.ok(roundTrip(1,2950,31,29,3050,5)!.changeOz<0);
assert.equal(roundTrip(1,3000,30,30,3000,3000),null);

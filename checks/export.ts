import assert from 'node:assert/strict';
import {portable} from '../ledger';
import {lot} from '../examples/lot';
const original={...lot,extra:'omit',holdings:[{...lot.holdings[0],notes:'omit',memo:'omit'}]};
const out=portable(original as any,new Date('2026-11-15T17:00:00Z'));
assert.ok(out.synthetic);
assert.ok(!JSON.stringify(out).includes('omit'));
assert.equal(original.holdings[0].notes,'omit');
assert.equal(out.holdings[0].fineOzPerUnit,.5);

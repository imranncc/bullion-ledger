import assert from 'node:assert/strict';
import {acquisition} from '../ledger';
import {lot} from '../examples/lot';
const item={...lot.holdings[0],costCad:120} as any;
assert.equal(acquisition([item]),120);
assert.equal(acquisition([item,{...item,costCad:0}]),120);
assert.equal(acquisition([item,{...item,costCad:null}]),null);
assert.equal(acquisition([]),null);

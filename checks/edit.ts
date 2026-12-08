import assert from 'node:assert/strict';
import {editLot} from '../ledger';
import {lot} from '../examples/lot';
const item={...lot.holdings[0],quantity:3} as any;
assert.equal(editLot(lot as any,item,true).holdings[0].quantity,3);
assert.equal(lot.holdings[0].quantity,2);
assert.throws(()=>editLot(lot as any,item,false),/Duplicate/);
assert.throws(()=>editLot({...lot,holdings:[]},item,true),/removed/);

import assert from 'node:assert/strict';
import * as s from '../lib/bullion/store';
import {lot} from '../examples/lot';
for(const user of ['a','b'])await s.savePortfolio(user,lot as any,0);
await s.runCheck();
const ids=['b:2026-11','a:2026-11'];
for(let i=0;i<2;i++)assert.deepEqual(await s.acknowledgeAlerts([ids[0],'future',...ids]),ids);
assert.equal((await s.readPendingAlerts()).length,0);

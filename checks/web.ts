import {start} from '../server';
import assert from 'node:assert/strict';
const server=await start();
try {
  const bound=server.address();
  assert.ok(bound && typeof bound!=='string');
  const url='http://127.0.0.1:'+bound.port;
  assert.match(await (await fetch(url)).text(),/Synthetic sandbox/);
  assert.match(await (await fetch(url+'/app.js')).text(),/manual checks only/);
  assert.equal((await (await fetch(url+'/api/portfolio')).json()).portfolio.holdings.length,1);
  for(const origin of ['', 'https://example.invalid',url]){
    const res=await fetch(url+'/api/check',{method:'POST',headers:origin?{origin}:{}});
    assert.equal(res.status,origin===url?200:403);
    if(res.ok)assert.equal((await res.json()).newAlerts.length,1);
  }
} finally {server.close();}

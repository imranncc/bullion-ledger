import {spawnSync} from 'node:child_process';
import {mkdtempSync,readFileSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import assert from 'node:assert/strict';
import {evaluate,valuePortfolio,validatePortfolio} from '../lib/bullion/engine';
import {fetchQuote} from '../lib/bullion/provider';
import {lot} from '../examples/lot';
const dir=mkdtempSync(join(tmpdir(),'bullion-example-'));
try {
  const q=await fetchQuote(),p=validatePortfolio(lot);
  assert.equal(valuePortfolio(p,q).rebalanceCad,300);
  assert.equal(evaluate(p,q,q.fetchedAt).eligible,true);
  const result=spawnSync('python3',['-B','-m','markets.demo',join(dir,'example')],{encoding:'utf8'});
  assert.equal(result.status,0,result.stderr);
  assert.match(result.stdout,/2026-04.*gold.*60, 3/);
  const rows=JSON.parse(readFileSync(join(dir,'example/inventory.json'),'utf8'));
  assert.deepEqual(rows.map((r:{metals:boolean})=>r.metals),[true,false]);
  assert.equal(evaluate(p,rows[0],q.fetchedAt).reason,'stale-quote');
  assert.equal(evaluate(p,{gold_usd:2000,silver_usd:25} as any,q.fetchedAt).eligible,false);
  const resultFile=JSON.parse(readFileSync(join(dir,'example/comparison.json'),'utf8'));
  assert.equal(resultFile.review.coverage.open_claims,1);
  assert.equal(resultFile.study.narrow.events[0][1],12.5);
  const edge=validatePortfolio({...lot,holdings:[{...lot.holdings[0],quantity:7},
    {...lot.holdings[0],id:'b',quantity:50,metal:'silver',fineOzPerUnit:1}]});
  assert.equal(valuePortfolio(edge,q).silverPct,12.5);
  assert.equal(evaluate(edge,q,q.fetchedAt).reason,'inside-band');
  assert.deepEqual(await fetchQuote(),q);
} finally {rmSync(dir,{recursive:true,force:true});}

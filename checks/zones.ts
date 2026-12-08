import assert from 'node:assert/strict';
import {quoteIsFresh} from '../lib/bullion/engine';
import {fetchQuote} from '../lib/bullion/provider';
const q=await fetchQuote();
assert.ok(quoteIsFresh({...q,goldAt:'2026-11-15T12:00:00-05:00'},q.fetchedAt));
assert.ok(!quoteIsFresh({...q,goldAt:'2026-11-15T17:00:00'},q.fetchedAt));
const t='2026-02-30T12:00:00Z';
assert.ok(!quoteIsFresh({...q,goldAt:t,silverAt:t,fetchedAt:t},'2026-03-02T12:00:00Z'));

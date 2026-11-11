import { DatabaseSync } from 'node:sqlite';
import { readFileSync } from 'node:fs';
import { drizzle } from 'drizzle-orm/sqlite-proxy';

const sqlite = new DatabaseSync(':memory:');
for (const name of ['0000_aberrant_forge','0001_bent_mentallo']) {
  sqlite.exec(readFileSync('drizzle/'+name+'.sql','utf8'));
}
const db = drizzle(async (query, params, method) => {
  const statement = sqlite.prepare(query);
  statement.setReturnArrays(true);
  if (method === 'run') { statement.run(...params); return {rows:[]}; }
  // Single-row readers use LIMIT 1. The proxy's get callback cannot
  // represent a missing row with its declared array result.
  if (method === 'get') throw new Error('Use a bounded select for optional rows');
  const rows: unknown[] = statement.all(...params);
  if (!rows.every(Array.isArray)) throw new Error('Expected positional SQLite rows');
  return {rows};
});
export const getDb = () => db;

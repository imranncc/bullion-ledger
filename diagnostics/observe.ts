import assert from 'node:assert/strict';

export function observe(label:string, values:readonly unknown[], expected:unknown) {
  assert.deepEqual(values, expected, label);
  console.log(JSON.stringify({label, values}));
}

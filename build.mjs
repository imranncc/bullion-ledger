import { build } from 'esbuild';
import { readdirSync } from 'node:fs';
import { spawnSync } from 'node:child_process';
const entries = process.argv[2] ? [process.argv[2]] : readdirSync('checks').filter(x=>x.endsWith('.ts')).map(x=>'checks/'+x);
for (const entry of entries) {
  const result = await build({entryPoints:[entry],bundle:true,platform:'node',format:'esm',write:false,packages:'external'});
  const child = spawnSync(process.execPath,['--input-type=module'],{input:result.outputFiles[0].contents,stdio:['pipe','inherit','inherit']});
  if (child.status !== 0) process.exit(child.status || 1);
  console.log('PASS',entry);
}

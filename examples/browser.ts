import {start} from '../server';
import {spawn} from 'node:child_process';

const server=await start();
try {
  const address=server.address();
  if (!address || typeof address==='string') throw Error('No loopback address');
  const proc=spawn('python3',['-B','checks/browser.py','http://127.0.0.1:'+address.port],{stdio:'inherit'});
  process.exitCode=await new Promise<number>((resolve,reject)=>{
    proc.once('error',reject);
    proc.once('close',code=>resolve(code??1));
  });
} finally {server.close();}

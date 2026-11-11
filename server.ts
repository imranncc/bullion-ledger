import {build} from 'esbuild';
import {readFileSync} from 'node:fs';
import {createServer} from 'node:http';
import * as portfolio from './app/api/portfolio/route';
import * as market from './app/api/market/route';
import * as alerts from './app/api/alerts/route';
import * as check from './app/api/check/route';
import * as ack from './app/api/check/ack/route';
import {savePortfolio} from './lib/bullion/store';
import {lot} from './examples/lot';
type Handler=(request:Request)=>Promise<Response>;
const routes:Map<string,Record<string,Handler>> = new Map(Object.entries({'/api/portfolio':portfolio,'/api/market':market,'/api/check':check,'/api/check/ack':ack,'/api/alerts':alerts}));
export async function start(port=0) {
  const js=await build({entryPoints:['app/main.tsx'],bundle:true,jsx:'automatic',write:false,define:{'process.env.NODE_ENV':'"production"'}});
  const assets=new Map([
    ['/', ['text/html','<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>Bullion Lab · synthetic</title><link rel=stylesheet href=/style.css><div role=note style="padding:10px;background:#ffe4a6;text-align:center;position:relative;z-index:100">Synthetic sandbox · 15 Nov 2026 at 17:00 UTC · Fictional entries only · Stop the process to erase</div><div id=lab></div><script src=/app.js></script>']],
    ['/app.js',['text/javascript',js.outputFiles[0].text]],['/style.css',['text/css',readFileSync('app/globals.css','utf8')]]
  ]);
  await savePortfolio('fixture',lot as any,0);
  const server=createServer(async (req,res)=>{
    try {
      const host='127.0.0.1:'+req.socket.localPort, origin='http://'+host;
      res.setHeader('Cache-Control','no-store');
      res.setHeader('Content-Security-Policy',"default-src 'self'; style-src 'self' 'unsafe-inline'; frame-ancestors 'none'");
      if(req.headers.host!==host || (req.headers.origin && req.headers.origin!==origin) || (req.method!=='GET' && req.headers.origin!==origin)) return res.writeHead(403).end();
      const asset=assets.get(req.url!);
      if(asset && req.method==='GET') return res.writeHead(200,{'Content-Type':asset[0]+'; charset=utf-8'}).end(asset[1]);
      const route=routes.get(req.url!);
      if(!route || !['GET','PUT','POST'].includes(req.method!) || !Object.hasOwn(route,req.method!)) return res.writeHead(404).end();
      let body='';
      req.setEncoding('utf8');
      for await(const chunk of req){body+=chunk;if(body.length>200000)return res.writeHead(413).end();}
      const response=await route[req.method!](new Request(origin+req.url,{method:req.method,headers:req.headers as any,body:body||undefined}));
      res.writeHead(response.status,{'Content-Type':'application/json'}).end(await response.text());
    } catch { res.writeHead(500).end(); }
  });
  await new Promise<void>((resolve,reject)=>server.once('error',reject).listen(port,'127.0.0.1',resolve));
  return server;
}

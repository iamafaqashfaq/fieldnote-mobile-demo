import { spawn } from 'node:child_process';
import { createServer } from 'node:http';
import { readFile, mkdir } from 'node:fs/promises';
import { extname, resolve } from 'node:path';
import { tmpdir } from 'node:os';
import { mkdtemp } from 'node:fs/promises';

const root = resolve('build/web');
const types = {'.js':'text/javascript','.wasm':'application/wasm','.json':'application/json','.html':'text/html','.svg':'image/svg+xml','.png':'image/png','.ttf':'font/ttf','.otf':'font/otf','.bin':'application/octet-stream'};
const server = createServer(async (req,res) => {
  const path = resolve(root, '.' + new URL(req.url,'http://localhost').pathname);
  if (!path.startsWith(root + '/') && path !== root) { res.writeHead(403).end(); return; }
  const file = path === root ? resolve(root,'index.html') : path;
  try { res.writeHead(200, {'Content-Type':types[extname(file)] || 'application/octet-stream'}); res.end(await readFile(file)); }
  catch { res.writeHead(404).end(); }
});
await new Promise(resolve => server.listen(8765,'127.0.0.1',resolve));
const profile = await mkdtemp(tmpdir() + '/fieldnote-chrome-');
const browser = spawn(process.env.CHROME || 'google-chrome', [
  '--headless=new','--no-sandbox','--disable-dev-shm-usage','--use-angle=swiftshader',
  '--enable-unsafe-swiftshader','--remote-debugging-port=9225','--remote-debugging-address=127.0.0.1',
  '--user-data-dir=' + profile,'about:blank'
], {stdio:'ignore'});
const delay = ms => new Promise(resolve => setTimeout(resolve,ms));
let ws;
try {
  let target;
  for(let i=0;i<40;i++) {
    try { const tabs = await (await fetch('http://127.0.0.1:9225/json/list')).json(); target = tabs.find(t=>t.type==='page'); if(target)break; } catch {}
    await delay(250);
  }
  if (!target) throw Error('No local test browser target');
  ws = new WebSocket(target.webSocketDebuggerUrl);
  await new Promise((resolve,reject)=>{ws.onopen=resolve;ws.onerror=reject;});
  let n=0;
  const pending = new Map();
  ws.onmessage = event => { const m=JSON.parse(event.data); if(m.id && pending.has(m.id)) { const p = pending.get(m.id); pending.delete(m.id); m.error ? p.reject(m.error) : p.resolve(m.result); } };
  function call(method,params={}) {
    return new Promise((resolve,reject)=>{const id=++n;pending.set(id,{resolve,reject});ws.send(JSON.stringify({id,method,params}));});
  }
  async function evaluate(expression) { const r=await call('Runtime.evaluate',{expression,returnByValue:true}); return r.result?.value; }
  async function waitFor(expression) {
    for(let i=0;i<100;i++){if(await evaluate(expression))return;await delay(150);}
    throw Error('Timed out checking: '+expression);
  }
  await call('Page.enable');
  await call('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});
  await call('Page.navigate',{url:'http://127.0.0.1:8765'});
  await waitFor("document.querySelector('flutter-view') !== null");
  await delay(1500);
  await mkdir('demo-evidence',{recursive:true});
  const {data}=await call('Page.captureScreenshot',{format:'jpeg',quality:82});
  if(data.length < 6000) throw Error('Screenshot appears blank');
  // The always-visible top-right status control toggles simulated connectivity.
  await call('Input.dispatchMouseEvent',{type:'mousePressed',x:348,y:34,button:'left',clickCount:1});
  await call('Input.dispatchMouseEvent',{type:'mouseReleased',x:348,y:34,button:'left',clickCount:1});
  await waitFor("JSON.parse(localStorage.getItem('fieldnote.demo.client-v1') || '{}').online === false");
  await call('Page.reload');
  await waitFor("document.querySelector('flutter-view') !== null");
  await delay(1500);
  const {data:offline}=await call('Page.captureScreenshot',{format:'jpeg',quality:82});
  const fs=await import('node:fs/promises');
  await fs.writeFile('demo-evidence/dashboard.jpg',Buffer.from(data,'base64'));
  await fs.writeFile('demo-evidence/offline-reopened.jpg',Buffer.from(offline,'base64'));
  for (const [name,source] of [['dashboard',data],['offline-reopened',offline]]) {
    for(let i=0;i<source.length;i+=1000) console.log('FIELDNOTE_SCREEN '+name+' '+String(i/1000).padStart(3,'0')+' '+source.slice(i,i+1000));
  }
  console.log('PASS: real Flutter web render at 390x844, connectivity persisted in localStorage and page reopened.');
} finally {
  ws?.close(); browser.kill(); server.close();
}

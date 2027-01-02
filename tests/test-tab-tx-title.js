'use strict';
const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const file=process.argv[2]||require('node:path').join(__dirname,'../dashboard/assets/app.js');
const code=fs.readFileSync(file,'utf8').split('/* XLX_TAB_TITLE_V1')[1].split('function historyCallKey')[0];
const segment='/* XLX_TAB_TITLE_V1'+code;
let sequence=0;
async function scenario(page,hidden){
 const listeners={}, timers=new Map(), document={hidden,title:'XLX',addEventListener:(k,f)=>listeners[k]=f};
 let pending=[],requests=0;
 const context={page,document,reflectorName:'XLX',window:{addEventListener:(k,f)=>listeners[k]=f},AbortController,
 setTimeout:(f,ms)=>{timers.set(++sequence,{f,ms});return sequence;},clearTimeout:id=>timers.delete(id),
 fetch:()=>{requests++;return new Promise(resolve=>pending.push(resolve));}};
 vm.createContext(context);vm.runInContext(segment,context);
 const flush=()=>new Promise(resolve=>setImmediate(resolve));
 const reply=async(active,ok=true)=>{pending.shift()({ok,json:async()=>({ok,active})});await flush();};
 const poll=()=>{const item=[...timers.entries()].find(([,t])=>t.ms>=5000);assert(item);timers.delete(item[0]);item[1].f();};
 if(page==='ao-vivo'&&!hidden){
  assert.equal(requests,0);document.hidden=true;listeners.visibilitychange();
 }
 assert.equal(requests,1);
 await reply({C:{callsign:'PU2AAA'},D:{callsign:'PY2BBB'}});
 assert.match(document.title,/^PU2AAA \+ PY2BBB TX/);
 context.updateTitle({connected_count:10,modules:{C:{transmission:{callsign:'STALE'}}}});
 assert.match(document.title,/^PU2AAA/);
 poll();await reply({});assert.doesNotMatch(document.title,/ TX/);
 poll();await reply({C:{callsign:'PU2AAA'}});assert.match(document.title,/^PU2AAA TX/);
 poll();await reply({},false);assert.doesNotMatch(document.title,/ TX/);assert([...timers.values()].some(t=>t.ms===15000));
 poll();
 if(page==='ao-vivo'){document.hidden=false;listeners.visibilitychange();}
 else listeners.pagehide();
 await reply({C:{callsign:'STALE'}});
 assert.doesNotMatch(document.title,/STALE/);assert.equal(timers.size,0);
}
(async()=>{await scenario('ao-vivo',false);await scenario('ranking',false);await scenario('ao-vivo',true);console.log('PASS: foreground, hidden, other page, multi-TX, EOT, failure, backoff, late response');})().catch(e=>{console.error(e);process.exitCode=1;});

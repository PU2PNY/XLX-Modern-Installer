const assert=require('assert');const fs=require('fs');const vm=require('vm');
const source=fs.readFileSync(process.argv[2],'utf8'),prefix=process.argv[3]||'xlxmodern',refresh=prefix==='xlx026'?'xlx026RefreshDistances':'xlxmodernRefreshTxDistances';
const start=source.indexOf('/* UI-031 — approximate distance from the connected gateway IP'),end=source.indexOf('function '+prefix+'Install'+(prefix==='xlx026'?'StandbyWeather':'WeatherPlacement')+'(',start);assert(start>=0&&end>start);
let now=100000,requests=0,timerId=0,timers=new Map(),responses=[],nodes=[];
function node(m,stream,call){let text='— KM',link=null;const d={turnModule:m,geoStream:String(stream),geoStart:String(stream*10),geoGateway:call,geoSuffix:'B'};return {dataset:{},title:'',closest:()=>({dataset:d}),querySelector:()=>link,replaceChildren(x){link=x;text='';},get textContent(){return link?link.textContent:text},set textContent(x){link=null;text=x}}}
function row(stream,gateway,km){return {stream_id:String(stream),started_at:String(stream*10),gateway,gateway_suffix:'B',km,reason:km===null?'gateway_unavailable':'available'}}
const doc={hidden:false,documentElement:{lang:'pt-BR'},querySelectorAll:()=>nodes,createElement:()=>({style:{},setAttribute(){}})};
const ctx={page:'ao-vivo',document:doc,Date:{now:()=>now},AbortController,setTimeout:(fn,ms)=>{timers.set(++timerId,{fn,at:now+ms});return timerId},clearTimeout:id=>timers.delete(id),fetch:async()=>{requests++;let r=responses.shift();if(r instanceof Error)throw r;return {ok:true,json:async()=>r}}};
vm.createContext(ctx);vm.runInContext(source.slice(start,end),ctx);
(async()=>{
 const go=()=>ctx[refresh](true),data=distances=>({ok:true,distances});
 let a=node('A',1,'PY2TEST'),c=node('C',2,'ON4TEST');nodes=[a,c];responses.push(data({A:row(1,'PY2TEST',196)}));await go();assert.equal(a.textContent,'≈ 196 KM');assert.equal(c.textContent,'— KM');assert.equal(requests,1);
 // Recreated cards, after the other module switches stream: A must never blink.
 a=node('A',1,'PY2TEST');c=node('C',3,'ON4TEST');nodes=[a,c];await go();assert.equal(a.textContent,'≈ 196 KM');assert.equal(c.textContent,'— KM');assert.equal(requests,1);
 now+=1000;responses.push(data({A:row(1,'PY2TEST',null),C:row(2,'ON4TEST',9605)}));await go();assert.equal(a.textContent,'≈ 196 KM');assert.equal(c.textContent,'— KM');assert.equal(requests,2);
 now+=3000;responses.push(new Error('network'));await go();assert.equal(a.textContent,'≈ 196 KM');assert.equal(c.textContent,'— KM');
 now+=10000;responses.push(data({C:row(3,'ON4TEST',9605)}));await go();assert.equal(a.textContent,'≈ 196 KM');assert.equal(c.textContent,'≈ 9.605 KM');const before=requests;await go();assert.equal(requests,before);
 // Real new stream must not inherit another stream distance.
 nodes=[node('A',4,'PY2TEST'),node('C',3,'ON4TEST')];await go();assert.equal(nodes[0].textContent,'— KM');assert.equal(nodes[1].textContent,'≈ 9.605 KM');
 // Standby then same current identity: memory remains and is reapplied on redraw.
 nodes=[];await go();nodes=[node('C',3,'ON4TEST')];await go();assert.equal(nodes[0].textContent,'≈ 9.605 KM');assert.equal(requests,before);assert.equal(timers.size,0);
 console.log('PASS per-stream cache, partial response, redraw, other module, stale response, network failure, retry, new stream isolation, standby, no redundant fetch');
})().catch(e=>{console.error(e);process.exitCode=1});

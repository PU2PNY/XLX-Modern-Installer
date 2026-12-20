const assert=require('assert'),fs=require('fs'),vm=require('vm');
const source=fs.readFileSync(process.argv[2],'utf8'),p=process.argv[3]||'xlxmodern',end=source.indexOf('function '+p+'Install'+(p==='xlx026'?'StandbyWeather':'WeatherPlacement')+'('),start=source.indexOf('/* UI-031 — approximate distance from the connected gateway IP');
assert(start>=0&&end>start);
let now=100000;
const doc={documentElement:{lang:'pt-BR'},createElement:()=>({style:{},setAttribute(){}})};
const ctx={page:'ao-vivo',document:doc,Date:{now:()=>now}};vm.createContext(ctx);vm.runInContext(source.slice(start,end),ctx);
function node(m,stream,call,suffix='B',proto='C4FM/YSF'){let text='— KM',link=null;let d={turnModule:m,geoStream:String(stream),geoStart:String(stream*10),geoGateway:call,geoSuffix:suffix,geoProtocol:proto};return {dataset:{},title:'',closest:()=>({dataset:d}),querySelector:()=>link,replaceChildren(x){link=x;text='';},get textContent(){return link?link.textContent:text},set textContent(x){link=null;text=x}}}
function row(stream,gateway,km,suffix='B',protocol='YSF'){return {stream_id:String(stream),started_at:String(stream*10),gateway,gateway_suffix:suffix,protocol,km,reason:km===null?'gateway_unavailable':'available'}}
const apply=(nodes,distances)=>ctx[p+'ApplyGatewayDistances'](nodes,distances?{distances}:null);
let a=node('A',1,'PY2TEST','','DMR'),c=node('C',2,'ON4TEST');apply([a,c],{A:row(9,'PY2TEST',196,'B','DMR'),C:row(2,'ON4TEST',9605)});assert.equal(a.textContent,'≈ 196 KM');assert.equal(c.textContent,'≈ 9.605 KM');
a=node('A',10,'PY2TEST','B','DMR');c=node('C',3,'ON4TEST','');apply([a,c]);assert.equal(a.textContent,'≈ 196 KM');assert.equal(c.textContent,'≈ 9.605 KM');
now+=5000;apply([a,c],{A:row(11,'PY2TEST',null,'','DMR')});assert.equal(a.textContent,'≈ 196 KM');
for(const x of [node('A',12,'OTHER','B','DMR'),node('A',12,'PY2TEST','C','DMR'),node('A',12,'PY2TEST','B','YSF'),node('B',12,'PY2TEST','B','DMR')]){apply([x],{A:row(11,'PY2TEST',196,'B','DMR')});assert.equal(x.textContent,'— KM');}
now+=15000;assert.equal(apply([a,c]).length,2);assert.equal(a.textContent,'≈ 196 KM');
now+=40000;apply([a,c]);assert.equal(a.textContent,'— KM');assert.equal(c.textContent,'— KM');
console.log('PASS gateway identity, protocol/suffix isolation, changed streams, missing suffix, partial/unavailable, refresh, expiry');

(async()=>{
 let nodes=[],requests=0,timerId=0,timers=new Map(),responses=[];
 doc.hidden=false;doc.querySelectorAll=()=>nodes;
 Object.assign(ctx,{AbortController,setTimeout:(fn,ms)=>{timers.set(++timerId,{fn,at:now+ms});return timerId},clearTimeout:id=>timers.delete(id),fetch:async()=>{requests++;const r=responses.shift();if(r instanceof Error)throw r;return {ok:true,json:async()=>r}}});
 const go=()=>ctx[p+(p==='xlx026'?'RefreshDistances':'RefreshTxDistances')](true);
 nodes=[node('A',20,'PY2NEW','','DMR')];responses.push({ok:true,distances:{A:row(21,'PY2NEW',196,'B','DMR')}});await go();assert.equal(nodes[0].textContent,'≈ 196 KM');assert.equal(requests,1);
 nodes=[node('A',22,'PY2NEW','B','DMR')];await go();assert.equal(nodes[0].textContent,'≈ 196 KM');assert.equal(requests,1);
 now+=20000;responses.push(new Error('network'));await go();assert.equal(nodes[0].textContent,'≈ 196 KM');assert.equal(requests,2);
 now+=2000;responses.push({ok:true,distances:{A:row(23,'PY2NEW',200,'B','DMR')}});await go();assert.equal(nodes[0].textContent,'≈ 200 KM');assert.equal(requests,3);
 nodes=[];await go();assert.equal(timers.size,0);
 console.log('PASS bounded retries, no duplicate fetch on new stream, revalidation, network error retention, standby');
})().catch(e=>{console.error(e);process.exitCode=1});

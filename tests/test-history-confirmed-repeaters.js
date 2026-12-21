const fs=require('fs'),vm=require('vm'),assert=require('assert/strict');
const src=fs.readFileSync(process.argv[2],'utf8'),p=src.includes('function xlx026EnableRepeaterButtons')?'xlx026':'xlxmodern';
const block=src.slice(src.indexOf('function historyMarkConfirmedRepeater('),src.indexOf('function hotspotRepeaterMarkup('));
const calls=[];
function fixture(call,eligible,confirmed,paused=false,inHistory=true){
 const classes=new Set(),buttons=[],status={innerHTML:'Online',querySelector(s){if(s==='[data-dmr-pause-fallback]')return paused?fallback:null;return this.innerHTML.includes('history-link-badge')?{}:null;}},fallback={innerHTML:'Online',querySelector(){return this.innerHTML.includes('history-link-badge')?{}:null;}};
 const row={querySelector(s){return s==='.history-status-cell'?status:null}};
 const n={dataset:{repeaterCall:call,repeaterEligible:eligible?'1':'0'},title:'',classList:{add(...x){x.forEach(y=>classes.add(y))},contains(x){return classes.has(x)}},closest(s){return s==='#historyRows'&&inHistory?{}:s==='tr'?row:null},querySelector(){return null},appendChild(b){buttons.push(b)}};
 return {n,classes,buttons,status,fallback,confirmed};
}
const entries=[fixture('RPT123',true,true),fixture('RPT456',false,true,true),fixture('HOT123',false,false),fixture('OUT123',false,true,false,false)];
const ctx={document:{createElement(){return {setAttribute(){},addEventListener(){}}}},esc:String};
ctx[p+'BaseCall']=x=>x;
ctx[p+'RepeaterInfo']=async x=>{calls.push(x);return entries.find(e=>e.n.dataset.repeaterCall===x).confirmed?{city:'Test'}:null};
ctx[p+'DistanceLabel']=ctx[p+'DistanceText']=()=> 'Link';
vm.createContext(ctx);vm.runInContext(block,ctx);
(async()=>{await ctx[p+'EnableRepeaterButtons']({querySelectorAll(){return entries.map(e=>e.n)}});
assert.equal(entries[0].buttons[0].textContent,'I');assert(entries[0].classes.has('gateway-confirmed-repeater'));assert.match(entries[0].status.innerHTML,/LINK/);assert.match(entries[1].fallback.innerHTML,/LINK/);assert.equal(entries[1].status.innerHTML,'Online');assert.equal(entries[2].buttons.length,0);assert.equal(entries[2].status.innerHTML,'Online');assert(!calls.includes('OUT123'));assert.equal(calls.length,3);console.log('PASS: confirmed self/other, cached lookup candidate, hotspot negative, pause preserved, outside history skipped');})().catch(e=>{console.error(e);process.exitCode=1});

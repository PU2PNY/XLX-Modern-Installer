const assert=require('node:assert/strict'),fs=require('node:fs'),vm=require('node:vm');
const source=fs.readFileSync(process.argv[2]||'dashboard/assets/app.js','utf8');
const match=source.match(/function xlxVuShowCriticalAlert\([\s\S]*?\n\}/);
assert.ok(match);
const context={setTimeout:()=>1,clearTimeout:()=>{},xlxVuRenderCriticalAlert:()=>{},XLX_VU_ALERT_DURATION_MS:7000,xlxVuAlertEntries:new Map(),xlxVuAlertTimers:new Map(),xlxVuAlertLastPeak:new Map(),xlxVuAlertedStreams:new Set()};
vm.createContext(context);vm.runInContext(match[0],context);
const tx={started_at:1700000000}; const base=tx.started_at*1000;
for(const offset of [0,999,1000,1999]) {context.xlxVuShowCriticalAlert('C',tx,'C',base+offset);assert.equal(context.xlxVuAlertEntries.size,0);}
context.xlxVuShowCriticalAlert('C',tx,'C',base+2000);assert.equal(context.xlxVuAlertEntries.size,1);
context.xlxVuShowCriticalAlert('D',{started_at:1700000000.25},'D',base+1249);assert.equal(context.xlxVuAlertEntries.size,1);
context.xlxVuShowCriticalAlert('D',{started_at:1700000000.25},'D',base+1250);assert.equal(context.xlxVuAlertEntries.size,2);
context.xlxVuShowCriticalAlert('E',{},'E',base+5000);assert.equal(context.xlxVuAlertEntries.size,2);
console.log('VU startup guard PASS');

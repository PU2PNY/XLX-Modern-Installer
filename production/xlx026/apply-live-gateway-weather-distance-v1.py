#!/usr/bin/env python3
"""Guarded XLX026 production overlay. Default mode is read-only dry-run."""
from __future__ import annotations
import argparse, hashlib, json, os, shutil, stat, subprocess, tempfile, urllib.request
from datetime import datetime
from pathlib import Path

ROOT=Path("/var/www/html/xlxd")
BACKUP_ROOT=Path("/opt/xlx026-backups")
FILES={"common":ROOT/"api/common.php","app":ROOT/"assets/app.js","index":ROOT/"index.php","weather_js":ROOT/"assets/ham-weather-widget.js","weather_css":ROOT/"assets/ham-weather-widget.css"}
NEW_CSS_PATH=ROOT/"assets/live-gateway-weather-distance-v1.css"
BASELINE={
 "common":"b0ab768ecbb207c401814cc72ed0e596fa95e9aa41cc50b99c090ae4011e7d6e",
 "app":"081b45598cb0d1fbb02710d0c130e97e4e186fd1a2ec7706346374f69b74dbe1",
 "index":"d3d8bbcb89541ddde2ec174f13fa935bc12f908da276ed7b61092bbd50285c50",
 "weather_js":"056ccb9e7da1cf78fc99d5bff7f26df8b0b04dcb7c0253c43769d629aa392da5",
 "weather_css":"7c934676997fd158a31cd3e24e47b9c93c7ad1202f9346a60b352fa81e1c4103",
}
BACKUP_NAMES={"common":"api-common.php","app":"assets-app.js","index":"index.php","weather_js":"ham-weather-widget.js","weather_css":"ham-weather-widget.css"}

PHP_HELPER=r"""
/* LIVE-028 — map non-D-STAR stream operator to its exact STATION Via node. */
function xlx026_station_operator_index(array $gatewayIndex): array {
    $index=[];
    foreach($gatewayIndex as $items){
        if(!is_array($items)) continue;
        foreach($items as $station){
            if(!is_array($station)) continue;
            $call=xlx026_norm_call((string)($station['callsign']??''));
            $module=strtoupper(trim((string)($station['module']??'')));
            if($call===''||$module==='') continue;
            $index[$call.'|'.$module][]=$station;
        }
    }
    return $index;
}
function xlx026_find_stream_station_by_operator(array $index,string $operator,string $module,int $startedAt,string $protocol=''): ?array {
    $operator=xlx026_norm_call($operator);$module=strtoupper(trim($module));$protocol=strtoupper(trim($protocol));
    $expectedRadioSuffix=str_contains($protocol,'YSF')?'YSF':(str_contains($protocol,'DMR')?'DMR':'');
    if($operator===''||$module===''||$startedAt<=0)return null;
    $items=$index[$operator.'|'.$module]??[];
    if(!is_array($items)||$items===[])return null;
    $best=null;$bestDistance=PHP_INT_MAX;$bestIdentity='';$ambiguous=false;
    foreach($items as $station){
        if(!is_array($station))continue;
        $radioSuffix=strtoupper(trim((string)($station['radio_suffix']??'')));
        if($expectedRadioSuffix!==''&&$radioSuffix!==''&&$radioSuffix!==$expectedRadioSuffix)continue;
        $gateway=xlx026_norm_call((string)($station['gateway']??''));
        if($gateway==='')continue;
        $heard=(int)($station['heard_at']??0);
        if($heard<=0)continue;
        $distance=abs($heard-$startedAt);
        if($distance>2)continue;
        $gatewaySuffix=strtoupper(trim((string)($station['gateway_suffix']??'')));
        $identity=implode('|',[$gateway,$gatewaySuffix,$radioSuffix,(string)$heard]);
        if($distance<$bestDistance){$best=$station;$bestDistance=$distance;$bestIdentity=$identity;$ambiguous=false;}
        elseif($distance===$bestDistance&&$identity!==$bestIdentity){$ambiguous=true;}
    }
    return $ambiguous?null:$best;
}
"""

DISTANCE_JS=r"""
let xlx026ViewerLocation=null;
function xlx026DistanceText(key){
 const lang=String(document.documentElement.lang||'pt-BR').toLowerCase().slice(0,2);
 const labels={
  pt:{pending:'Distância: aguardando localização',viewer:'Localização deste painel indisponível',position:'Sem posição GPS/APRS recente do operador',unavailable:'Distância indisponível',straight:'Distância em linha reta',approx:'Distância aproximada',repeater:'REPETIDORA',network:'Redes cadastradas',offset:'Offset',link:'Acesso por link externo'},
  en:{pending:'Distance: waiting for location',viewer:'This panel location is unavailable',position:'No recent operator GPS/APRS position',unavailable:'Distance unavailable',straight:'Straight-line distance',approx:'Approximate distance',repeater:'REPEATER',network:'Registered networks',offset:'Offset',link:'External link access'},
  es:{pending:'Distancia: esperando ubicación',viewer:'Ubicación de este panel no disponible',position:'Sin posición GPS/APRS reciente del operador',unavailable:'Distancia no disponible',straight:'Distancia en línea recta',approx:'Distancia aproximada',repeater:'REPETIDORA',network:'Redes registradas',offset:'Desplazamiento',link:'Acceso por enlace externo'},
  fr:{pending:'Distance : localisation en attente',viewer:'Localisation de ce panneau indisponible',position:'Aucune position GPS/APRS récente de l’opérateur',unavailable:'Distance indisponible',straight:'Distance à vol d’oiseau',approx:'Distance approximative',repeater:'RÉPÉTEUR',network:'Réseaux enregistrés',offset:'Décalage',link:'Accès par lien externe'},
  de:{pending:'Entfernung: Standort wird ermittelt',viewer:'Standort dieses Panels nicht verfügbar',position:'Keine aktuelle GPS/APRS-Position des Operators',unavailable:'Entfernung nicht verfügbar',straight:'Luftlinienentfernung',approx:'Ungefähre Entfernung',repeater:'REPEATER',network:'Registrierte Netze',offset:'Offset',link:'Zugriff über externen Link'},
  it:{pending:'Distanza: in attesa della posizione',viewer:'Posizione di questo pannello non disponibile',position:'Nessuna posizione GPS/APRS recente dell’operatore',unavailable:'Distanza non disponibile',straight:'Distanza in linea retta',approx:'Distanza approssimativa',repeater:'RIPETITORE',network:'Reti registrate',offset:'Offset',link:'Accesso tramite link esterno'}
 };
 return (labels[lang]||labels.en)[key]||labels.en[key]||key;
}
function xlx026TimestampMs(value){
 const numeric=Number(value);
 if(Number.isFinite(numeric)&&numeric>0)return numeric<1000000000000?numeric*1000:numeric;
 return Date.parse(String(value||''));
}
function xlx026AprsBaseCall(value){return xlx026BaseCall(value).replace(/-[0-9]{1,2}$/,'');}
function xlx026HaversineKm(lat1,lon1,lat2,lon2){
 const values=[lat1,lon1,lat2,lon2].map(Number);
 if(!values.every(Number.isFinite))return null;
 const [aLat,aLon,bLat,bLon]=values;
 if(Math.abs(aLat)>90||Math.abs(bLat)>90||Math.abs(aLon)>180||Math.abs(bLon)>180)return null;
 const rad=v=>v*Math.PI/180,dLat=rad(bLat-aLat),dLon=rad(bLon-aLon);
 const h=Math.sin(dLat/2)**2+Math.cos(rad(aLat))*Math.cos(rad(bLat))*Math.sin(dLon/2)**2;
 return 6371.0088*2*Math.atan2(Math.sqrt(h),Math.sqrt(Math.max(0,1-h)));
}
function xlx026SelectAprsPosition(stations,callsign,nowMs=Date.now()){
 const call=String(callsign||'').trim().toUpperCase(),base=xlx026AprsBaseCall(call);
 if(!base||!Array.isArray(stations))return null;
 const candidates=stations.filter(row=>{
  if(!row||typeof row!=='object')return false;
  const stationCall=String(row.callsign||'').trim().toUpperCase();
  if(!stationCall||xlx026AprsBaseCall(stationCall)!==base)return false;
  const lat=Number(row.lat),lon=Number(row.lon);
  if(!Number.isFinite(lat)||!Number.isFinite(lon)||Math.abs(lat)>90||Math.abs(lon)>180)return false;
  const seen=xlx026TimestampMs(row.last_seen);
  if(!Number.isFinite(seen)||seen>nowMs+60000||nowMs-seen>900000)return false;
  return true;
 });
 const exact=candidates.filter(row=>String(row.callsign||'').trim().toUpperCase()===call);
 const selected=exact.length?exact:candidates;
 if(selected.length!==1)return null;
 const row=selected[0],seen=xlx026TimestampMs(row.last_seen);
 return {lat:Number(row.lat),lon:Number(row.lon),last_seen:String(row.last_seen||''),age_seconds:Math.max(0,(nowMs-seen)/1000),callsign:String(row.callsign||'')};
}
let xlx026AprsPositionSnapshot=null,xlx026AprsPositionSnapshotAt=0,xlx026AprsPositionSnapshotPromise=null,xlx026DistanceNextCheck=0;
async function xlx026LoadAprsPositionSnapshot(){
 const now=Date.now();
 if(xlx026AprsPositionSnapshotAt&&now-xlx026AprsPositionSnapshotAt<30000)return xlx026AprsPositionSnapshot;
 if(xlx026AprsPositionSnapshotPromise)return xlx026AprsPositionSnapshotPromise;
 xlx026AprsPositionSnapshotPromise=(async()=>{
  try{
   const response=await fetch('/api/digital-lab.php?distance='+now,{cache:'no-store',credentials:'same-origin'});
   if(!response.ok)throw new Error('APRS snapshot HTTP '+response.status);
   const data=await response.json();
   if(!data||data.ok!==true||data.stale===true||!Array.isArray(data.stations))throw new Error('APRS snapshot unavailable');
   xlx026AprsPositionSnapshot=data;xlx026AprsPositionSnapshotAt=Date.now();return data;
  }catch(_error){xlx026AprsPositionSnapshot=null;xlx026AprsPositionSnapshotAt=Date.now();return null;}
  finally{xlx026AprsPositionSnapshotPromise=null;}
 })();
 return xlx026AprsPositionSnapshotPromise;
}
async function xlx026RefreshTxDistances(force=false){
 if(page!=='ao-vivo')return;
 const nodes=[...document.querySelectorAll('#moduleGrid [data-tx-distance]')];
 if(!nodes.length)return;
 const now=Date.now();
 if(!force&&now<xlx026DistanceNextCheck)return;
 xlx026DistanceNextCheck=now+15000;
 if(!xlx026ViewerLocation){
  nodes.forEach(node=>{const value=xlx026DistanceText('viewer');if(node.textContent!==value)node.textContent=value;node.dataset.distanceState='unavailable';});
  return;
 }
 const snapshot=await xlx026LoadAprsPositionSnapshot();
 nodes.forEach(node=>{
  const position=snapshot?xlx026SelectAprsPosition(snapshot.stations,node.dataset.callsign,Date.now()):null;
  if(!position){const value=snapshot?xlx026DistanceText('position'):xlx026DistanceText('unavailable');if(node.textContent!==value)node.textContent=value;node.dataset.distanceState='unavailable';return;}
  const km=xlx026HaversineKm(position.lat,position.lon,xlx026ViewerLocation.latitude,xlx026ViewerLocation.longitude);
  if(km===null){const value=xlx026DistanceText('unavailable');if(node.textContent!==value)node.textContent=value;node.dataset.distanceState='unavailable';return;}
  const lang=String(document.documentElement.lang||'pt-BR').toLowerCase().slice(0,2),miles=lang==='en';
  const amount=miles?km*0.621371:km,unit=miles?'mi':'km';
  const formatted=new Intl.NumberFormat(document.documentElement.lang||'pt-BR',{maximumFractionDigits:1,minimumFractionDigits:1}).format(amount);
  const label=xlx026DistanceText(xlx026ViewerLocation.approximate?'approx':'straight');
  const place=[xlx026ViewerLocation.city,xlx026ViewerLocation.region].filter(Boolean).join(', ');
  const value=label+': '+formatted+' '+unit+(place?' · '+place:'');
  if(node.textContent!==value)node.textContent=value;
  node.dataset.distanceState='available';
  node.title='Posição pública APRS/D-PRS recebida há '+Math.round(position.age_seconds/60)+' min. Distância em linha reta; localização do visitante '+(xlx026ViewerLocation.approximate?'aproximada por IP':'autorizada pelo navegador')+'.';
 });
}
function xlx026InstallWeatherPlacement(){
 const grid=document.getElementById('moduleGrid'),root=document.getElementById('hamWeatherWidget'),parking=document.getElementById('hamWeatherParking');
 if(!grid||!root||!parking||!window.MutationObserver)return;
 const place=()=>{
  const mount=grid.querySelector('[data-weather-mount]'),destination=mount||parking;
  if(root.parentElement!==destination)destination.appendChild(root);
  const card=mount?.closest('.standby-v30');
  grid.querySelectorAll('.standby-v30-has-weather').forEach(old=>{if(old!==card)old.classList.remove('standby-v30-has-weather');});
  if(card)card.classList.add('standby-v30-has-weather');
 };
 new MutationObserver(()=>{place();xlx026RefreshTxDistances(true);}).observe(grid,{childList:true});
 place();
}
window.addEventListener('xlx026:viewer-location',event=>{
 const value=event.detail||{},latitude=Number(value.latitude),longitude=Number(value.longitude);
 xlx026ViewerLocation=value.available!==false&&Number.isFinite(latitude)&&Number.isFinite(longitude)&&Math.abs(latitude)<=90&&Math.abs(longitude)<=180
  ?{latitude,longitude,city:String(value.city||''),region:String(value.region||''),approximate:Boolean(value.approximate)}:null;
 xlx026RefreshTxDistances(true);
});
if(page==='ao-vivo')xlx026InstallWeatherPlacement();
"""

NEW_CSS_CONTENT=r"""/* LIVE-028 / UI-031 — verified gateway identity, distance and standby weather placement */
body[data-page="ao-vivo"] .tx-link-badge,body[data-page="ao-vivo"] .history-link-badge{display:inline-flex;align-items:center;justify-content:center;margin-right:6px;padding:2px 7px;border-radius:999px;color:#ffe3a0;background:rgba(255,193,7,.12);border:1px solid rgba(255,193,7,.62);font-size:9px;font-weight:900;letter-spacing:.06em;vertical-align:middle}
body[data-page="ao-vivo"] .history-status-wrap .history-link-badge{flex:0 0 auto;min-width:38px;padding:3px 5px;font-size:8px;line-height:1}
body[data-page="ao-vivo"] .gateway-repeater-badge{display:inline-flex;align-items:center;justify-content:center;margin-right:6px;padding:2px 7px;border-radius:999px;color:#b8f5ff;background:rgba(0,216,255,.10);border:1px solid rgba(0,216,255,.48);font-size:8px;font-weight:900;letter-spacing:.04em;vertical-align:middle}
body[data-page="ao-vivo"] #moduleGrid .tx-gateway-meta,body[data-page="ao-vivo"] #moduleGrid .tx-distance{display:block;margin-top:4px;font-size:10px;line-height:1.35;color:var(--muted);font-weight:600;overflow-wrap:anywhere}
body[data-page="ao-vivo"] #moduleGrid .tx-gateway-meta:empty{display:none}
body[data-page="ao-vivo"] #moduleGrid .tx-distance[data-distance-state="available"]{color:var(--text)}
body[data-page="ao-vivo"] #moduleGrid .standby-v30-weather-mount{display:block;position:relative;z-index:1;width:100%;min-width:0;max-width:100%;grid-column:1/-1;flex:1 1 100%;margin-top:12px}
body[data-page="ao-vivo"] #moduleGrid .standby-v30.standby-v30-has-weather{height:auto!important;min-height:0!important;max-height:none!important;overflow:visible!important}
body[data-page="ao-vivo"] #moduleGrid .standby-v30-weather-mount .hamwx-panel{margin-top:0;padding:12px;max-width:100%;min-width:0}
body[data-page="ao-vivo"] #moduleGrid .standby-v30-weather-mount .hamwx-head h2{font-size:16px}
body[data-page="ao-vivo"] #moduleGrid .standby-v30-weather-mount .hamwx-grid{grid-template-columns:repeat(3,minmax(0,1fr));gap:10px}
#hamWeatherParking[hidden]{display:none!important}
html[data-theme="light"] body[data-page="ao-vivo"] .tx-link-badge,html[data-theme="light"] body[data-page="ao-vivo"] .history-link-badge,body[data-theme="light"][data-page="ao-vivo"] .tx-link-badge,body[data-theme="light"][data-page="ao-vivo"] .history-link-badge{color:#755000;background:#fff3d5;border-color:#d4a13a}
html[data-theme="light"] body[data-page="ao-vivo"] .gateway-repeater-badge,body[data-theme="light"][data-page="ao-vivo"] .gateway-repeater-badge{color:#075577;background:#eaf2f6;border-color:#80b8c8}
@media(max-width:900px){body[data-page="ao-vivo"] #moduleGrid .standby-v30-weather-mount .hamwx-grid{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:620px){body[data-page="ao-vivo"] #moduleGrid .standby-v30-weather-mount .hamwx-grid{grid-template-columns:1fr}body[data-page="ao-vivo"] #moduleGrid .standby-v30-weather-mount .hamwx-panel{padding:9px}}
"""

def sha256(path):
    h=hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda:f.read(1024*1024),b""):h.update(chunk)
    return h.hexdigest()

def replace_once(text,old,new,label):
    count=text.count(old)
    if count!=1:raise RuntimeError(f"{label}: expected one match, found {count}")
    return text.replace(old,new,1)

def patch_common(text):
    text=replace_once(text,"\nfunction xlx026_apply_stream_station(","\n"+PHP_HELPER+"\nfunction xlx026_apply_stream_station(","insert operator matcher")
    text=replace_once(text,"    $dstarStations=xlx026_dstar_station_index();","    $dstarStations=xlx026_dstar_station_index();\n    $operatorStations=xlx026_station_operator_index($dstarStations);","build operator index")
    import re
    pattern=re.compile(r"(?P<indent>^[ \t]*)\$station=xlx026_find_stream_station\(\s*\$dstarStations,\s*\(string\)\(\$tx\['callsign'\]\?\?''\),\s*\(string\)\(\$tx\['suffix'\]\?\?''\),\s*\(string\)\(\$tx\['module'\]\?\?''\),\s*\(int\)\(\$tx\['started_at'\]\?\?0\)\s*\);",re.MULTILINE)
    def repl(m):
        i=m.group("indent")
        return i+"$station=xlx026_find_stream_station_by_operator(\n"+i+"    $operatorStations,\n"+i+"    (string)($tx['callsign']??''),\n"+i+"    (string)($tx['module']??''),\n"+i+"    (int)($tx['started_at']??0),\n"+i+"    (string)($tx['protocol']??'')\n"+i+");"
    text,count=pattern.subn(repl,text)
    if count!=2:raise RuntimeError(f"non-D-STAR lookups expected 2, got {count}")
    return text

def patch_app(text):
    text=replace_once(text,"function standbyCard(m,newest){",DISTANCE_JS+"\nfunction standbyCard(m,newest){","insert distance helpers")
    old_tx='     <strong class="tx-hotspot-repeater">'+'$'+'{gatewayHtml}</strong>'
    new_tx=('     <strong class="tx-hotspot-repeater">'+'$'+'{gatewayHtml}</strong>\n'
      '     <small class="tx-gateway-meta" data-gateway-meta></small>\n'
      '     <small class="tx-distance" data-tx-distance data-callsign="'+'$'+'{esc(tx.callsign)}" aria-live="polite">'+'$'+'{xlx026DistanceText('+"'"+'pending'+"'"+')}'+'</small>')
    text=replace_once(text,old_tx,new_tx,"TX card distance markup")
    tick=chr(96)
    old_standby="  </div>\n </article>"+tick+"\n}\n\nfunction toast("
    new_standby="  </div>\n  <div class=\"standby-v30-weather-mount\" data-weather-mount></div>\n </article>"+tick+"\n}\n\nfunction toast("
    text=replace_once(text,old_standby,new_standby,"standby weather mount")
    start=text.index("function hotspotRepeaterMarkup(x){")
    end=text.index("function historyStatusMarkup(x){",start)
    repeater=r"""function hotspotRepeaterMarkup(x){
 const callsign=xlx026BaseCall((x&&x.callsign)||''),raw=String((x&&x.gateway)||'').trim(),normalized=raw.toUpperCase(),gatewayCall=xlx026BaseCall(raw);
 const unknown=!raw||normalized==='NÃO IDENTIFICADO'||normalized==='GATEWAY NÃO IDENTIFICADO'||normalized==='GATEWAY / REPETIDORA NÃO IDENTIFICADO';
 if(unknown)return '<span class="hotspot-repeater-empty">—</span>';
 const different=callsign!==''&&gatewayCall!==''&&gatewayCall!==callsign;
 const stationConfirmed=xlx026StationProvesGateway(x),verifiedLink=different&&stationConfirmed;
 const repeaterEligible=xlx026RepeaterEligible(x,gatewayCall,callsign);
 const gatewaySuffix=String((x&&x.gateway_suffix)||'').trim().toUpperCase(),rawParts=raw.split(/\s+/);
 const suffixAlreadyPresent=gatewaySuffix&&rawParts.length>1&&rawParts[1].toUpperCase()===gatewaySuffix;
 const displayed=[gatewayCall||raw,gatewaySuffix&&!suffixAlreadyPresent?gatewaySuffix:''].filter(Boolean).join(' ');
 const repAttr=gatewayCall?' data-repeater-call="'+esc(gatewayCall)+'" data-repeater-eligible="'+(repeaterEligible?'1':'0')+'"':'';
 const linkLabel=xlx026DistanceText('link');
 const linkBadge=verifiedLink?'<span class="history-link-badge tx-link-badge" title="'+esc(linkLabel)+'" aria-label="'+esc(linkLabel)+'">LINK</span>':'';
 return '<span class="gateway-display'+(different?' gateway-different':'')+'"'+repAttr+'>'+linkBadge+'<span class="gateway-value">'+esc(displayed)+'</span></span>';
}

"""
    text=text[:start]+repeater+text[end:]
    start=text.index("function historyStatusMarkup(x){")
    end=text.index("function historyToggleMarkup(",start)
    status=r"""function historyStatusMarkup(x){
 const call=xlx026BaseCall((x&&x.callsign)||''),gatewayRaw=String((x&&x.gateway)||'').trim(),gateway=xlx026BaseCall(gatewayRaw);
 const gatewayKnown=gateway!==''&&!/NÃO\s+IDENTIFICADO|GATEWAY\s*\/?\s*REPETIDORA\s+NÃO\s+IDENTIFICADO/i.test(gatewayRaw);
 const stationConfirmed=xlx026StationProvesGateway(x),viaLink=call!==''&&gatewayKnown&&gateway!==call&&stationConfirmed;
 if(viaLink){
  const label=xlx026DistanceText('link');
  return '<span class="history-link-badge" title="'+esc(label)+' — '+esc(gateway)+'" aria-label="'+esc(label)+' — '+esc(gateway)+'">LINK</span>';
 }
 return onlineBadge(Boolean(x&&x.online));
}

"""
    text=text[:start]+status+text[end:]
    text=replace_once(text,"  const call=xlx026BaseCall(n.dataset.repeaterCall||'');\n  if(!call)continue;","  const call=xlx026BaseCall(n.dataset.repeaterCall||'');\n  if(!call||n.dataset.repeaterEligible!=='1')continue;","gate RadioID lookup")
    import re
    pattern=re.compile(r"  n\.dataset\.gatewayType='repeater';\n  n\.classList\.add\('has-repeater-info','gateway-confirmed-repeater'\);\n  n\.title='Repetidora confirmada no RadioID\.net';\n  const row=n\.closest\('tr'\);\n  if\(row\)\{\n   const nameCell=row\.querySelector\('\.history-name-cell'\);\n   const cityCell=row\.querySelector\('\.history-city-cell'\);\n   const city=String\(info\.city\|\|''\)\.trim\(\);\n   const state=String\(info\.state\|\|''\)\.trim\(\);\n   const place=\[city,state\]\.filter\(Boolean\)\.join\(', '\);\n   const repName=city\?.*\n",re.MULTILINE)
    new_block="""  n.dataset.gatewayType='repeater';
  n.classList.add('has-repeater-info','gateway-confirmed-repeater');
  n.title='Repetidora confirmada no RadioID.net';
  if(!n.querySelector('.gateway-repeater-badge')){
   const badge=document.createElement('span');
   badge.className='gateway-repeater-badge';
   badge.textContent=xlx026DistanceText('repeater');
   const value=n.querySelector('.gateway-value');
   if(value)value.before(badge);else n.appendChild(badge);
  }
  const city=String(info.city||'').trim(),state=String(info.state||'').trim();
  const place=[city,state].filter(Boolean).join(', ');
  const meta=n.closest('.tx-v30-details')?.querySelector('[data-gateway-meta]');
  if(meta){
   const details=[place,info.frequency?String(info.frequency)+' MHz':'',info.offset?xlx026DistanceText('offset')+' '+String(info.offset)+' MHz':'',info.network?xlx026DistanceText('network')+': '+String(info.network):'',info.color_code?'CC '+String(info.color_code):''].filter(Boolean);
   meta.textContent=details.join(' · ');
   n.title='Repetidora confirmada no RadioID.net — '+details.join(' · ');
  }
  const row=n.closest('tr');
  if(row){
   const nameCell=row.querySelector('.history-name-cell');
   const cityCell=row.querySelector('.history-city-cell');
   const repName=city?'Repetidora '+city+(state?' '+state:''):'Repetidora '+call;
"""
    text,count=pattern.subn(new_block,text)
    if count!=1:raise RuntimeError(f"RadioID detail block expected 1, got {count}")
    text=replace_once(text," xlxVuEnsureStyles();\n const active=live&&live.active?live.active:{};"," xlxVuEnsureStyles();\n xlx026RefreshTxDistances();\n const active=live&&live.active?live.active:{};","refresh distance in live cycle")
    return text

def patch_index(text):
    marker="<?php if ($page === 'ao-vivo'): ?><link rel=\"stylesheet\" href=\"assets/ao-vivo-final-bundle-v1.css?v=<?=asset_version('assets/ao-vivo-final-bundle-v1.css')?>\"><?php endif; ?>"
    addition=marker+"\n<?php if ($page === 'ao-vivo'): ?><link rel=\"stylesheet\" href=\"assets/live-gateway-weather-distance-v1.css?v=<?=asset_version('assets/live-gateway-weather-distance-v1.css')?>\"><?php endif; ?>"
    text=replace_once(text,marker,addition,"load scoped CSS")
    old="""<!-- XLX026 HAM WEATHER WIDGET V1 -->
 <section class="hamwx-panel panel" id="hamWeatherWidget" aria-label="Clima e condições de propagação para radioamadores">
  <div class="hamwx-skeleton">Carregando clima e propagação...</div>
 </section>
<!-- /XLX026 HAM WEATHER WIDGET V1 -->"""
    new="""<!-- XLX026 HAM WEATHER WIDGET V1 -->
 <div id="hamWeatherParking" hidden>
  <section class="hamwx-panel panel" id="hamWeatherWidget" aria-label="Clima e condições de propagação para radioamadores">
   <div class="hamwx-skeleton">Carregando clima e propagação...</div>
  </section>
 </div>
<!-- /XLX026 HAM WEATHER WIDGET V1 -->"""
    return replace_once(text,old,new,"park weather widget")

def patch_weather_js(text):
    old="    const w=data.weather,s=data.space||{},l=data.location,scales=s.scales||{R:0,S:0,G:0};"
    new=old+"""
    const latitude=Number(l?.latitude),longitude=Number(l?.longitude);
    const viewerLocation=l&&Number.isFinite(latitude)&&Number.isFinite(longitude)&&Math.abs(latitude)<=90&&Math.abs(longitude)<=180
      ?{available:true,latitude,longitude,city:String(l.city||''),region:String(l.region||''),approximate:Boolean(l.approximate)}
      :{available:false};
    window.dispatchEvent(new CustomEvent('xlx026:viewer-location',{detail:viewerLocation}));"""
    return replace_once(text,old,new,"publish visitor location")

def validate_baseline():
    if not BACKUP_ROOT.is_dir():raise RuntimeError("Backup directory unavailable")
    inputs={}
    for key,path in FILES.items():
        if not path.is_file():raise RuntimeError("Missing production file "+str(path))
        actual=hashlib.sha256(path.read_bytes()).hexdigest()
        if actual!=BASELINE[key]:raise RuntimeError("Baseline mismatch "+key+": "+actual)
        inputs[key]=path.read_text(encoding="utf-8")
    if NEW_CSS_PATH.exists():raise RuntimeError("New CSS already exists; refusing overwrite")
    return inputs

def run_command(args):
    result=subprocess.run(args,text=True,capture_output=True)
    if result.returncode!=0:raise RuntimeError("Command failed: "+" ".join(args)+"\n"+result.stdout+"\n"+result.stderr)
    return result

def stage_and_lint(outputs):
    with tempfile.TemporaryDirectory(prefix="xlx026-live028-dryrun-",dir=str(BACKUP_ROOT)) as tmp:
        folder=Path(tmp)
        names={"common":"api-common.php","app":"assets-app.js","index":"index.php","weather_js":"ham-weather-widget.js","new_css":"live-gateway-weather-distance-v1.css"}
        for key,name in names.items():(folder/name).write_text(outputs[key],encoding="utf-8")
        run_command(["php","-l",str(folder/"api-common.php")])
        run_command(["php","-l",str(folder/"index.php")])
        if shutil.which("node"):
            run_command(["node","--check",str(folder/"assets-app.js")])
            run_command(["node","--check",str(folder/"ham-weather-widget.js")])
        else:print("[SKIP] Node not installed on VPS; repository CI covers JavaScript syntax.")
        css=(folder/"live-gateway-weather-distance-v1.css").read_text(encoding="utf-8")
        if css.count("{")!=css.count("}"):raise RuntimeError("CSS brace balance failed")
        return {key:hashlib.sha256(value.encode("utf-8")).hexdigest() for key,value in outputs.items()}

def backup_files(folder):
    folder.mkdir(mode=0o700,parents=True,exist_ok=False)
    manifest={"created_at":datetime.now().astimezone().isoformat(),"baseline":BASELINE,"files":{}}
    for key,path in FILES.items():
        target=folder/BACKUP_NAMES[key];shutil.copy2(path,target)
        manifest["files"][key]={"backup":target.name,"sha256":hashlib.sha256(target.read_bytes()).hexdigest()}
    (folder/"manifest.json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
    os.chmod(folder/"manifest.json",0o600)

def atomic_write(path,content,reference=None):
    tmp=path.with_name(path.name+".live028.tmp");tmp.write_text(content,encoding="utf-8")
    if reference and reference.exists():
        st=os.stat(reference);os.chmod(tmp,stat.S_IMODE(st.st_mode));os.chown(tmp,st.st_uid,st.st_gid)
    else:os.chmod(tmp,0o644);os.chown(tmp,0,0)
    os.replace(tmp,path)

def restore_backup(folder):
    manifest_path=folder/"manifest.json"
    if not manifest_path.is_file():raise RuntimeError("Backup manifest missing")
    manifest=json.loads(manifest_path.read_text(encoding="utf-8"))
    if manifest.get("baseline")!=BASELINE:raise RuntimeError("Backup baseline manifest does not match this release")
    for key,path in FILES.items():
        source=folder/BACKUP_NAMES[key]
        if not source.is_file():raise RuntimeError("Missing backup "+str(source))
        expected=manifest.get("files",{}).get(key,{}).get("sha256")
        actual=hashlib.sha256(source.read_bytes()).hexdigest()
        if not expected or actual!=expected:raise RuntimeError("Backup integrity failure for "+key)
        tmp=path.with_name(path.name+".rollback.tmp")
        shutil.copy2(source,tmp)
        os.replace(tmp,path)
    if NEW_CSS_PATH.exists():NEW_CSS_PATH.unlink()
    for key,path in FILES.items():
        actual=hashlib.sha256(path.read_bytes()).hexdigest()
        if actual!=BASELINE[key]:raise RuntimeError("Rollback verification failed for "+key)
    print("ROLLBACK PASS — original files restored and hashes verified; new CSS removed.")
    print("Backup:",folder)

def http_health():
    for url in ["https://xlx026.net/ao-vivo","https://xlx026.net/api/status.php","https://xlx026.net/api/live.php?ts=1","https://xlx026.net/api/digital-lab.php"]:
        req=urllib.request.Request(url,headers={"User-Agent":"XLX026 guarded deployment health check"})
        with urllib.request.urlopen(req,timeout=10) as response:
            if response.status!=200:raise RuntimeError("HTTP health check failed "+url)
            print("HTTP",response.status,url)

def main():
    parser=argparse.ArgumentParser()
    group=parser.add_mutually_exclusive_group()
    group.add_argument("--dry-run",action="store_true")
    group.add_argument("--apply",action="store_true")
    group.add_argument("--rollback",action="store_true")
    parser.add_argument("--backup-dir",default="")
    args=parser.parse_args()
    if os.geteuid()!=0:raise SystemExit("Run as root through authorized SentinelX.")
    if args.rollback:
        if not args.backup_dir:raise SystemExit("--rollback requires --backup-dir")
        restore_backup(Path(args.backup_dir));return
    inputs=validate_baseline()
    outputs={"common":patch_common(inputs["common"]),"app":patch_app(inputs["app"]),"index":patch_index(inputs["index"]),"weather_js":patch_weather_js(inputs["weather_js"]),"new_css":NEW_CSS_CONTENT}
    staged=stage_and_lint(outputs)
    print("DRY-RUN PASS — exact active baseline matched; temporary PHP/JS/CSS checks passed.")
    print("Staged SHA-256:",json.dumps(staged,sort_keys=True))
    if not args.apply:
        print("No production file was written. Promotion requires PR/CI approval.")
        return
    if run_command(["systemctl","is-active","xlxd"]).stdout.strip()!="active":raise RuntimeError("xlxd inactive before deployment")
    pid_before=run_command(["systemctl","show","-p","MainPID","--value","xlxd"]).stdout.strip()
    backup=BACKUP_ROOT/("LIVE_GATEWAY_WEATHER_DISTANCE_"+datetime.now().strftime("%Y%m%d_%H%M%S"))
    backup_files(backup)
    try:
        atomic_write(FILES["common"],outputs["common"],FILES["common"])
        atomic_write(FILES["app"],outputs["app"],FILES["app"])
        atomic_write(FILES["index"],outputs["index"],FILES["index"])
        atomic_write(FILES["weather_js"],outputs["weather_js"],FILES["weather_js"])
        atomic_write(NEW_CSS_PATH,outputs["new_css"])
        with tempfile.TemporaryDirectory(prefix="xlx026-live028-verify-",dir=str(BACKUP_ROOT)) as tmp:
            folder=Path(tmp)
            for name,path in [("api-common.php",FILES["common"]),("assets-app.js",FILES["app"]),("index.php",FILES["index"]),("ham-weather-widget.js",FILES["weather_js"]),("live-gateway-weather-distance-v1.css",NEW_CSS_PATH)]:
                shutil.copy2(path,folder/name)
            run_command(["php","-l",str(folder/"api-common.php")]);run_command(["php","-l",str(folder/"index.php")])
            if shutil.which("node"):
                run_command(["node","--check",str(folder/"assets-app.js")]);run_command(["node","--check",str(folder/"ham-weather-widget.js")])
        http_health()
        if run_command(["systemctl","is-active","xlxd"]).stdout.strip()!="active":raise RuntimeError("xlxd inactive after deployment")
        pid_after=run_command(["systemctl","show","-p","MainPID","--value","xlxd"]).stdout.strip()
        print("APPLY PASS — atomic dashboard overlay installed; no service restart issued.")
        print("XLXD PID before/after:",pid_before,pid_after)
        print("Rollback backup:",backup)
    except Exception:
        print("Verification failed; restoring exact backup.")
        restore_backup(backup)
        raise

if __name__=="__main__":
    main()

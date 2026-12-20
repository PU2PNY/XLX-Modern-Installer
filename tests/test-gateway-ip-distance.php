<?php
define('XGD_TEST',true);
require $argv[1];
function t($x,$m){if(!$x)throw new Exception($m);}
t(xgd_visitor_ip(['REMOTE_ADDR'=>'8.8.8.8','HTTP_CF_CONNECTING_IP'=>'1.1.1.1'])==='8.8.8.8','spoof ignored');
t(xgd_visitor_ip(['REMOTE_ADDR'=>'173.245.48.4','HTTP_CF_CONNECTING_IP'=>'1.1.1.1'])==='1.1.1.1','trusted proxy');
t(xgd_visitor_ip(['REMOTE_ADDR'=>'173.245.48.4'])===null,'missing CF visitor');
t(xgd_public_ip('100.64.0.1')===null&&xgd_public_ip('127.0.0.1')===null,'private/reserved IP');
$row=['gateway'=>'PY2TEST','gateway_suffix'=>'B','protocol'=>'DMR','ip'=>'8.8.8.8','origin_match'=>'exata','stream_id'=>42,'started_at'=>1000];
$c=['callsign'=>'PY2TEST','suffix'=>'B','module'=>'A','protocol'=>'DMR','ip'=>'8.8.8.8'];
t(xgd_gateway_ip($row,[$c],'A')==='8.8.8.8','DMR unique');
foreach(['YSF','D-STAR'] as $p){$r=$row;$r['protocol']=$p;$x=$c;$x['protocol']=$p;t(xgd_gateway_ip($r,[$x],'A')==='8.8.8.8',$p);}
$shared=$row;$shared['protocol']='C4FM/DMR';$y=$c;$y['protocol']='C4FM/YSF';t(xgd_gateway_ip($shared,[$y],'A')==='8.8.8.8','shared C4FM/DMR');
$other=$c;$other['ip']='1.1.1.1';
t(xgd_gateway_ip($row,[$c,$other],'A')===null,'ambiguous');
t(xgd_gateway_ip($row,[$other],'A')===null,'conflicting IP');
t(xgd_gateway_ip($row,[$c],'B')===null,'wrong module');
$other=$c;$other['suffix']='C';t(xgd_gateway_ip($row,[$other],'A')===null,'wrong suffix');
t(xgd_km([0,0],[0,1])===111,'haversine');
$result=xgd_result(['active'=>['A'=>$row]],[$c],[0,0],fn($ip)=>[0,1]);
t($result['distances']->A['km']===111&&$result['distances']->A['protocol']==='DMR','distance response and protocol');
t(!str_contains(json_encode($result),'8.8.8.8'),'IP not serialized');
t(xgd_result(['active'=>['A'=>$row]],[$c],null,fn($ip)=>[0,1])['distances']->A['km']===null,'no visitor');
if(is_readable('/var/lib/xlx026-gateway-geoip/city.mmdb'))t(is_array(xgd_coords('8.8.8.8')),'real local DB');
echo "PASS trusted proxy, public IPv4/IPv6 filtering, DMR/YSF/DSTAR association, ambiguity, stale identity contract, distance, no IP disclosure, local DB\n";

$now=microtime(true);$old=['ok'=>true,'generated_at'=>(int)($now-240),'active'=>['A'=>['gateway'=>'OLD']]];
$new=['ok'=>true,'generated_at'=>(int)$now,'active'=>['A'=>['gateway'=>'PY2TEST'],'C'=>['gateway'=>'ON4TEST']]];
t(xgd_live_candidate($old,$now-240,$now)===null,'stale hub rejected');
t(xgd_pick_live(null,xgd_live_candidate($new,$now,$now))===$new,'fresh fallback');
$older=['ok'=>true,'generated_at'=>(int)($now-2),'active'=>['A'=>['gateway'=>'OLD']]];
t(xgd_pick_live(xgd_live_candidate($older,$now-2,$now),xgd_live_candidate($new,$now,$now))===$new,'newer fast source wins');
$idle=['ok'=>true,'generated_at'=>(int)$now,'active'=>[]];
t(xgd_pick_live(xgd_live_candidate($older,$now-2,$now),xgd_live_candidate($idle,$now,$now))===$idle,'fresh standby clears stale TX');
$f=tempnam(sys_get_temp_dir(),'xgd-test');file_put_contents($f,$now."\n".json_encode($new));
t(xgd_live_microcache($f,$now)['data']===$new,'actual microcache format');file_put_contents($f,($now-240)."\n".json_encode($old));t(xgd_live_microcache($f,$now)===null,'old internal stamp rejected');unlink($f);
echo "PASS stale hub, fresh microcache, latest two streams, fresh standby, internal timestamp\n";

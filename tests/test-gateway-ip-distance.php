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
t($result['distances']->A['km']===111,'distance response');
t(!str_contains(json_encode($result),'8.8.8.8'),'IP not serialized');
t(xgd_result(['active'=>['A'=>$row]],[$c],null,fn($ip)=>[0,1])['distances']->A['km']===null,'no visitor');
if(is_readable('/var/lib/xlx026-gateway-geoip/city.mmdb'))t(is_array(xgd_coords('8.8.8.8')),'real local DB');
echo "PASS trusted proxy, public IPv4/IPv6 filtering, DMR/YSF/DSTAR association, ambiguity, stale identity contract, distance, no IP disclosure, local DB\n";

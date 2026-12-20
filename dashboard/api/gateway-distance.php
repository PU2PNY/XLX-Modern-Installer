<?php
declare(strict_types=1);
/* Gateway / visitor distance, local DB-IP City Lite (CC BY 4.0).
 * No remote lookup, no visitor/gateway coordinates or IPs in response/cache.
 * Cloudflare ranges: https://www.cloudflare.com/ips-v4 and /ips-v6 (2026-12-20).
 */
function xgd_in_cidr(string $ip,string $cidr): bool {
    [$net,$bits]=explode('/',$cidr,2);
    $a=@inet_pton($ip);$b=@inet_pton($net);$bits=(int)$bits;
    if($a===false||$b===false||strlen($a)!==strlen($b))return false;
    $n=intdiv($bits,8);$r=$bits%8;
    return substr($a,0,$n)===substr($b,0,$n)&&(!$r||((ord($a[$n])^ord($b[$n]))&(255<<(8-$r)))===0);
}
function xgd_public_ip(mixed $value): ?string {
    $ip=trim((string)$value);
    if(filter_var($ip,FILTER_VALIDATE_IP,FILTER_FLAG_NO_PRIV_RANGE|FILTER_FLAG_NO_RES_RANGE)===false)return null;
    foreach(['100.64.0.0/10','198.18.0.0/15','192.0.2.0/24','198.51.100.0/24','203.0.113.0/24','224.0.0.0/4','240.0.0.0/4','2001:db8::/32','ff00::/8','::ffff:0:0/96'] as $range) if(xgd_in_cidr($ip,$range))return null;
    return $ip;
}
function xgd_visitor_ip(array $server): ?string {
    $remote=xgd_public_ip($server['REMOTE_ADDR']??'');
    if($remote===null)return null;
    $ranges=['173.245.48.0/20','103.21.244.0/22','103.22.200.0/22','103.31.4.0/22','141.101.64.0/18','108.162.192.0/18','190.93.240.0/20','188.114.96.0/20','197.234.240.0/22','198.41.128.0/17','162.158.0.0/15','104.16.0.0/13','104.24.0.0/14','172.64.0.0/13','131.0.72.0/22','2400:cb00::/32','2606:4700::/32','2803:f800::/32','2405:b500::/32','2405:8100::/32','2a06:98c0::/29','2c0f:f248::/32'];
    foreach($ranges as $range)if(xgd_in_cidr($remote,$range))return xgd_public_ip($server['HTTP_CF_CONNECTING_IP']??'');
    return $remote; // Do not trust forwarded headers from a direct peer.
}
function xgd_protocol(mixed $value): string {
    $p=strtoupper(trim((string)$value));
    if(str_contains($p,'DMR')&&(str_contains($p,'C4FM')||str_contains($p,'YSF')))return 'C4FM/DMR';
    if(str_contains($p,'D-STAR')||str_contains($p,'DSTAR')||in_array($p,['DCS','DEXTRA','DPLUS','G3','ICOM G3'],true))return 'DSTAR';
    if(str_contains($p,'YSF')||str_contains($p,'C4FM'))return 'YSF';
    if(str_contains($p,'DMR'))return 'DMR';
    return $p;
}
function xgd_gateway_ip(array $row,array $connections,string $module): ?string {
    $call=strtoupper(trim((string)($row['gateway']??'')));
    $suffix=strtoupper(trim((string)($row['gateway_suffix']??'')));
    $p=xgd_protocol($row['protocol']??'');
    if($call===''||!preg_match('/^[A-Z0-9][A-Z0-9\/-]{2,15}$/D',$call))return null;
    $ips=[];
    foreach($connections as $c){
        if(!is_array($c)||strtoupper(trim((string)($c['callsign']??'')))!==$call||strtoupper(trim((string)($c['module']??'')))!==$module)continue;
        $cs=strtoupper(trim((string)($c['suffix']??'')));
        if($suffix!==''&&$cs!==$suffix)continue;
        $cp=xgd_protocol($c['protocol']??'');
        if($p!==$cp&&!($p==='C4FM/DMR'&&in_array($cp,['YSF','DMR'],true)))continue;
        $ip=xgd_public_ip($c['ip']??'');
        if($ip!==null)$ips[$ip]=true;
    }
    if(count($ips)!==1)return null;
    $ip=array_key_first($ips);
    $observed=xgd_public_ip($row['ip']??'');
    // A conflicting live endpoint must not be attributed to this gateway.
    if($observed!==null&&$observed!==$ip)return null;
    if($observed===null&&($row['origin_match']??'')!=='exata')return null;
    return $ip;
}
function xgd_coords(string $ip): ?array {
    $base='/var/lib/xlx026-gateway-geoip';
    if(xgd_public_ip($ip)===null||!is_readable($base.'/city.mmdb')||!is_executable($base.'/mmdblookup')||!function_exists('proc_open'))return null;
    $proc=@proc_open([$base.'/mmdblookup','--file',$base.'/city.mmdb','--ip',$ip,'location'],[0=>['pipe','r'],1=>['pipe','w'],2=>['pipe','w']],$pipes);
    if(!is_resource($proc))return null;
    fclose($pipes[0]);$out=stream_get_contents($pipes[1],4096);fclose($pipes[1]);fclose($pipes[2]);$rc=proc_close($proc);
    if($rc!==0||!is_string($out))return null;
    if(!preg_match('/"latitude":\s*([-+]?\d+(?:\.\d+)?)\s*<double>/',$out,$a)||!preg_match('/"longitude":\s*([-+]?\d+(?:\.\d+)?)\s*<double>/',$out,$b))return null;
    $lat=(float)$a[1];$lon=(float)$b[1];
    if(!is_finite($lat)||!is_finite($lon)||abs($lat)>90||abs($lon)>180)return null;
    // City-scale coordinates only; never returned or persisted.
    return [round($lat,1),round($lon,1)];
}
function xgd_km(array $a,array $b): int {
    $lat1=deg2rad($a[0]);$lat2=deg2rad($b[0]);$dl=$lat2-$lat1;$dn=deg2rad($b[1]-$a[1]);
    $h=sin($dl/2)**2+cos($lat1)*cos($lat2)*sin($dn/2)**2;
    return (int)round(6371.0088*2*asin(sqrt(max(0,min(1,$h)))));
}
function xgd_snapshot(string $path,int $maxAge): ?array {
    clearstatcache(true,$path);
    $stamp=@filemtime($path);
    if($stamp===false||time()-$stamp>$maxAge||$stamp>time()+5)return null;
    $raw=@file_get_contents($path,false,null,0,4194304);
    $data=is_string($raw)?json_decode($raw,true):null;
    return is_array($data)?$data:null;
}
/* Prefer the newest fresh Live source, even when an older hub snapshot already exists. */
function xgd_live_candidate(?array $data,float $stamp,float $now,int $maxAge=8): ?array {
    if(!is_array($data)||($data['ok']??false)!==true||!is_array($data['active']??null))return null;
    $generated=$data['generated_at']??null;
    if(!is_numeric($generated)||abs($now-(float)$generated)>$maxAge||abs($now-$stamp)>$maxAge)return null;
    return ['data'=>$data,'stamp'=>$stamp,'generated'=>(float)$generated];
}
function xgd_live_microcache(string $file,float $now,int $maxAge=8): ?array {
    clearstatcache(true,$file);
    $mtime=@filemtime($file);
    if($mtime===false||abs($now-$mtime)>$maxAge)return null;
    $raw=@file_get_contents($file,false,null,0,4194304);
    $nl=is_string($raw)?strpos($raw,"\n"):false;
    if($nl===false)return null;
    $stamp=substr($raw,0,$nl);
    if(!is_numeric($stamp))return null;
    $data=json_decode(substr($raw,$nl+1),true);
    return xgd_live_candidate(is_array($data)?$data:null,(float)$stamp,$now,$maxAge);
}
function xgd_pick_live(?array $hub,?array $micro): ?array {
    if($hub===null)return $micro['data']??null;
    if($micro===null)return $hub['data']??null;
    // Prefer the newest generation; tie-break using the write timestamp.
    return ($micro['generated']>$hub['generated']||($micro['generated']===$hub['generated']&&$micro['stamp']>=$hub['stamp']))?$micro['data']:$hub['data'];
}
function xgd_current_live(string $hubFile,string $microFile): ?array {
    $now=microtime(true);
    $hub=xgd_snapshot($hubFile,8);
    $stamp=@filemtime($hubFile);
    $candidate=$stamp!==false?xgd_live_candidate($hub,(float)$stamp,$now):null;
    return xgd_pick_live($candidate,xgd_live_microcache($microFile,$now));
}
function xgd_result(array $live,array $connections,?array $viewer,callable $lookup): array {
    $out=[];
    foreach(($live['active']??[]) as $module=>$row){
        if(!is_array($row)||!preg_match('/^[A-Z]$/D',(string)$module))continue;
        $item=['stream_id'=>(string)($row['stream_id']??''),'started_at'=>(string)($row['started_at']??''),'gateway'=>(string)($row['gateway']??''),'gateway_suffix'=>(string)($row['gateway_suffix']??''),'protocol'=>xgd_protocol($row['protocol']??''),'km'=>null,'reason'=>'gateway_unavailable'];
        if($viewer===null){$item['reason']='viewer_unavailable';}
        else{
            $ip=xgd_gateway_ip($row,$connections,(string)$module);
            $geo=$ip!==null?$lookup($ip):null;
            if($geo!==null){$item['km']=xgd_km($viewer,$geo);$item['reason']='available';}
        }
        $out[$module]=$item;
    }
    return ['ok'=>true,'distances'=>(object)$out];
}
if(defined('XGD_TEST'))return;
header('Content-Type: application/json; charset=utf-8');
header('Cache-Control: private, no-store, max-age=0');
header('X-Content-Type-Options: nosniff');
if(($_SERVER['REQUEST_METHOD']??'GET')!=='GET'){http_response_code(405);echo '{"ok":false}';exit;}
$cacheDir=is_file('/var/cache/xlx026-dashboard/status.json')?'/var/cache/xlx026-dashboard':'/var/cache/xlx-dashboard';
$live=xgd_current_live('/run/xlx026-live-hub/latest.json',$cacheDir.'/live-fast.cache');
$status=xgd_snapshot($cacheDir.'/status.json',60);
$connections=$status['connections']??[];
if(!is_array($live)||empty($live['active'])||!is_array($connections)){echo '{"ok":true,"distances":{}}';exit;}
$visitor=xgd_visitor_ip($_SERVER);
$viewer=$visitor!==null?xgd_coords($visitor):null;
echo json_encode(xgd_result($live,$connections,$viewer,'xgd_coords'),JSON_UNESCAPED_UNICODE|JSON_INVALID_UTF8_SUBSTITUTE);

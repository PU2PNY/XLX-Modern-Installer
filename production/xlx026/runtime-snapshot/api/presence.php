<?php
declare(strict_types=1);
require_once __DIR__ . '/common.php';
require_once __DIR__ . '/radioid-current-alias.php';

/* XLX026_VISUAL_PRESENCE_DMR15S_OTHER8S: panel only; never modifies reflector state. */
function xlx_presence_visual_calls(array $rows, ?array $snapshot, float $now): array {
    $normal=array_values(array_unique(array_column($rows,'callsign')));
    if (!$snapshot || !is_numeric($snapshot['updated_at']??null) ||
        !is_numeric($snapshot['started_at']??null) || !is_array($snapshot['seen']??null) ||
        $now-(float)$snapshot['updated_at']>2.5 || (float)$snapshot['updated_at']>$now+2 ||
        $now-(float)$snapshot['started_at']<8) return $normal;
    $supported=['D-STAR/DExtra','D-STAR/DPlus','D-STAR/DCS','DMR','C4FM/YSF','Icom G3','IMRS','XLX Interlink'];
    $identities=[];
    foreach ($rows as $r) {
        $key=$r['protocol'].'|'.$r['ip'];
        $identities[$key][$r['callsign'].'|'.$r['suffix']]=true;
    }
    $calls=[];
    foreach ($rows as $r) {
        $key=$r['protocol'].'|'.$r['ip'];
        $at=$snapshot['seen'][$key]??null;
        // Ambiguity/shared addresses and unobserved protocols retain authoritative state.
        $tracked=in_array($r['protocol'],$supported,true) && count($identities[$key])===1 &&
            is_numeric($at) && (float)$at<=$now+2;
        $timeout=$r['protocol']==='DMR'?15.0:8.0;
        if (!$tracked || $now-(float)$at<=$timeout) $calls[$r['callsign']]=true;
    }
    return array_keys($calls);
}
function xlx_presence_visual_snapshot(): ?array {
    $p='/run/xlx026-panel-presence/last.json';
    if (!is_readable($p) || filesize($p)>524288) return null;
    $raw=@file_get_contents($p);
    $d=is_string($raw)?json_decode($raw,true):null;
    return is_array($d)?$d:null;
}

function xlx_presence_compute(string $xml, string $log, int $stamp, int $now): array {
    $rows = [];
    foreach (node_blocks($xml) as $b) {
        [$call,$suffix] = split_call_suffix(tag_value($b,'Callsign'));
        if (!$call) continue;
        $protocol = protocol_label(tag_value($b,'Protocol'));
        $module = strtoupper(substr(trim(tag_value($b,'LinkedModule')),0,1)) ?: '?';
        if ($module === '?' && $protocol === 'DMR') $module = 'C';
        $rows[] = ['callsign'=>$call,'suffix'=>$suffix,'protocol'=>$protocol,'module'=>$module,'ip'=>tag_value($b,'IP'),'via'=>tag_value($b,'Via'),'peer'=>tag_value($b,'Peer'),'connected_at'=>strtotime(tag_value($b,'ConnectTime'))?:0,'last_activity'=>strtotime(tag_value($b,'LastHeardTime'))?:0];
    }
    $tz = new DateTimeZone('America/Sao_Paulo');
    $year = (new DateTimeImmutable('@'.$now))->setTimezone($tz)->format('Y');
    foreach (explode("\n",$log) as $line) {
        if (!preg_match('/^(\d{1,2} [A-Za-z]{3}, \d{2}:\d{2}:\d{2}): (New client|Client)\s+([A-Z0-9]+)(?:\s+([A-Z0-9]+))?\s+at\s+([0-9A-Fa-f:.]+)\s+(added|removed) with protocol\s+([A-Za-z0-9+_-]+)(?: on module\s+([A-Z]))?\s*$/D',trim($line),$m)) continue;
        $time = DateTimeImmutable::createFromFormat('!Y d M, H:i:s',$year.' '.$m[1],$tz);
        if (!$time) continue;
        $at = $time->getTimestamp();
        if ($at > $now+2 && $time->format('m') === '12') $at = $time->modify('-1 year')->getTimestamp();
        if ($at < $stamp || $at > $now+2) continue;
        $call=norm_call($m[3]); $suffix=strtoupper($m[4]??''); $ip=$m[5]; $protocol=protocol_label($m[7]); $module=$m[8]??'?';
        if (!$call || !filter_var($ip,FILTER_VALIDATE_IP)) continue;
        if ($m[6]==='removed') {
            $rows=array_values(array_filter($rows,static fn($r)=>!($r['callsign']===$call && $r['suffix']===$suffix && $r['ip']===$ip && $r['protocol']===$protocol && ($module==='?' || $r['module']==='?' || $r['module']===$module))));
        } else {
            $exists=false;
            foreach($rows as $r) if ($r['callsign']===$call && $r['suffix']===$suffix && $r['ip']===$ip && $r['protocol']===$protocol && ($module==='?' || $r['module']==='?' || $r['module']===$module)) {$exists=true;break;}
            if (!$exists) $rows[]=['callsign'=>$call,'suffix'=>$suffix,'protocol'=>$protocol,'module'=>$module,'ip'=>$ip,'via'=>'','peer'=>'','connected_at'=>$at,'last_activity'=>$at];
        }
    }
    foreach ($rows as &$row) xlx026_current_radioid_call($row);
    unset($row);
    $rows=public_connections($rows,xlxd_self_addresses());
    $calls=xlx_presence_visual_calls($rows,xlx_presence_visual_snapshot(),microtime(true));
    sort($calls,SORT_STRING);
    return ['ok'=>true,'calls'=>$calls,'connected_count'=>count($rows)];
}

function xlx_presence_read(): array {
    $path=cfg()['xml_path'];
    clearstatcache(true,$path);
    $stamp=filemtime($path);
    $now=time();
    if (!$stamp || $now-$stamp>35) throw new RuntimeException('snapshot unavailable');
    $xml=xlx_read_complete_xml($path);
    clearstatcache(true,$path);
    if (filemtime($path)!==$stamp) throw new RuntimeException('snapshot changed');
    $f=fopen('/var/log/xlx.log','rb');
    if (!$f) throw new RuntimeException('log unavailable');
    $size=fstat($f)['size'];
    $offset=max(0,$size-131072);
    fseek($f,$offset);
    if ($offset) fgets($f);
    $log=stream_get_contents($f,131072);
    fclose($f);
    if (!is_string($log)) throw new RuntimeException('log unavailable');
    $end=strrpos($log,"\n");
    $log=$end===false?'':substr($log,0,$end+1);
    // Refuse an incomplete/stale log window instead of reporting false offline.
    if ($offset && preg_match('/^(\d{1,2} [A-Za-z]{3}, \d{2}:\d{2}:\d{2}):/m',$log,$first)) {
        $tz=new DateTimeZone('America/Sao_Paulo');
        $year=(new DateTimeImmutable('@'.$now))->setTimezone($tz)->format('Y');
        $firstAt=DateTimeImmutable::createFromFormat('!Y d M, H:i:s',$year.' '.$first[1],$tz);
        if ($firstAt && $firstAt->getTimestamp()>$stamp+1 && $firstAt->getTimestamp()<=$now+2) throw new RuntimeException('log window incomplete');
    }
    return xlx_presence_compute($xml,$log,$stamp,$now);
}
if (realpath($_SERVER['SCRIPT_FILENAME']??'')===__FILE__) {
    header('Content-Type: application/json; charset=utf-8');
    header('Cache-Control: no-store, no-cache, must-revalidate, max-age=0');
    try { echo json_encode(xlx_presence_read(),JSON_THROW_ON_ERROR); }
    catch(Throwable $e) { http_response_code(503); echo '{"ok":false}'; }
}

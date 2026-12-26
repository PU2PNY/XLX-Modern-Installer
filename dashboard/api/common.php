<?php
declare(strict_types=1);
/* XLXMODERN_IDENTITY_CONFIDENCE_V1 */
function cfg(): array { static $c; return $c ??= require dirname(__DIR__) . '/config.php'; }
function json_out(array $data,int $status=200): never { http_response_code($status); header('Content-Type: application/json; charset=utf-8'); header('Cache-Control: no-store, no-cache, must-revalidate, max-age=0'); echo json_encode($data,JSON_UNESCAPED_UNICODE|JSON_UNESCAPED_SLASHES); exit; }
function norm_call(string $v): string { $v=strtoupper(trim($v)); $v=preg_replace('/[^A-Z0-9\/\- ]/','',$v)??''; return trim(explode(' ',preg_replace('/\s+/',' ',$v)??$v)[0]); }
function split_call_suffix(string $v): array { $v=trim(preg_replace('/\s+/',' ',$v)??$v); $p=explode(' ',$v); return [norm_call($p[0]??''),strtoupper(trim($p[1]??''))]; }
function qrz_url(string $c): string { return 'https://www.qrz.com/db/'.rawurlencode(norm_call($c)); }
/*
 * Protocol identity vs. display.
 *  - protocol_key():   canonical internal value (DMR, C4FM/YSF, D-STAR/DCS ...).
 *                      ALL logic must compare against this value, never a label.
 *                      Accepts raw xlxd tokens, canonical values and already
 *                      customised labels.
 *  - protocol_label(): display text; reads radio.protocol_labels (exposed by
 *                      cfg()['protocol_labels']) and falls back to the key.
 */
function protocol_token(string $p): string { return strtoupper(preg_replace('/[^A-Za-z0-9+]/','',trim($p))??''); }
function protocol_canonical_map(): array { return ['DMR'=>'DMR','DMRM'=>'DMR','DMRMMDVM'=>'DMR','DMRPLUS'=>'DMR','YSF'=>'C4FM/YSF','C4FMYSF'=>'C4FM/YSF','DCS'=>'D-STAR/DCS','DE'=>'D-STAR/DExtra','DEXTRA'=>'D-STAR/DExtra','DPLUS'=>'D-STAR/DPlus','DSTAR'=>'D-STAR','XLX'=>'XLX Interlink','G3'=>'Icom G3','IMRS'=>'IMRS']; }
function protocol_label_overrides(): array {
    static $o=null;
    if($o!==null) return $o;
    $o=[];
    try { $raw=cfg()['protocol_labels']??[]; } catch(Throwable $e){ $raw=[]; }
    if(!is_array($raw)) return $o;
    foreach($raw as $key=>$label){
        if(!is_string($key)||!is_string($label)) continue;
        $label=trim(preg_replace('/[\x00-\x1F\x7F]+/u',' ',$label)??'');
        if($label==='') continue;
        $o[$key]=mb_substr($label,0,40);
    }
    return $o;
}
function protocol_key(string $p): string {
    static $lookup=null;
    if($lookup===null){
        $lookup=[];
        foreach(protocol_label_overrides() as $canonical=>$label){ $lookup[protocol_token($label)]=$canonical; }
        foreach(protocol_canonical_map() as $canonical){ $lookup[protocol_token($canonical)]=$canonical; }
    }
    // Legacy tokenisation (kept bit-for-bit): lowercase letters are dropped.
    $legacy=strtoupper(preg_replace('/[^A-Z0-9+]/','',trim($p))??'');
    $map=protocol_canonical_map();
    if(isset($map[$legacy])) return $map[$legacy];
    // Already-canonical values and customised labels (e.g. "D-STAR/DExtra").
    $lenient=protocol_token($p);
    if(isset($lookup[$lenient])) return $lookup[$lenient];
    return $legacy?:'Não identificado';
}
function protocol_label(string $p): string { $key=protocol_key($p); return protocol_label_overrides()[$key]??$key; }
function flag_for_country_code(string $code): string {
    $code=strtoupper(trim($code));
    if(!preg_match('/^[A-Z]{2}$/',$code)) return '🌐';
    return html_entity_decode(
        '&#'.(127397+ord($code[0])).';&#'.(127397+ord($code[1])).';',
        ENT_NOQUOTES,
        'UTF-8'
    );
}
function country_from_xlxd_csv(string $call): ?array {
    static $prefixes=null;

    if($prefixes===null){
        $prefixes=[];
        $file=dirname(__DIR__,2).'/xlxd/pgs/country.csv';

        if(is_readable($file)){
            $handle=@fopen($file,'rb');

            if($handle){
                while(($row=fgets($handle,4096))!==false){
                    $tmp=explode(';',$row);
                    $name=trim((string)($tmp[0]??''));
                    $code=strtoupper(trim((string)($tmp[1]??'')));
                    $rawPrefixes=trim((string)($tmp[2]??''));

                    if(
                        $name===''
                        || !preg_match('/^[A-Z]{2}$/',$code)
                        || $rawPrefixes===''
                    ){
                        continue;
                    }

                    foreach(explode('-',$rawPrefixes) as $prefix){
                        $prefix=strtoupper(trim($prefix));
                        if($prefix!==''){
                            $prefixes[$prefix]=[
                                'code'=>$code,
                                'name'=>$name
                            ];
                        }
                    }
                }

                fclose($handle);
            }
        }
    }

    $c=norm_call($call);

    for($letters=min(4,strlen($c));$letters>=2;$letters--){
        $prefix=substr($c,0,$letters);

        if(isset($prefixes[$prefix])){
            $code=$prefixes[$prefix]['code'];

            return [
                'code'=>$code,
                'name'=>$prefixes[$prefix]['name'],
                'flag'=>flag_for_country_code($code)
            ];
        }
    }

    return null;
}
function country_for_call(string $call): array {
    $c=norm_call($call);
    $br=['PP','PQ','PR','PS','PT','PU','PV','PW','PX','PY','ZV','ZW','ZX','ZY','ZZ'];
    $p=substr($c,0,2);

    if(in_array($p,$br,true)) return ['code'=>'BR','name'=>'Brasil','flag'=>'🇧🇷'];
    if(str_starts_with($c,'K')||str_starts_with($c,'N')||str_starts_with($c,'W')||preg_match('/^A[A-L]/',$c)) return ['code'=>'US','name'=>'Estados Unidos','flag'=>'🇺🇸'];
    if(str_starts_with($c,'VE')||str_starts_with($c,'VA')) return ['code'=>'CA','name'=>'Canadá','flag'=>'🇨🇦'];
    if(str_starts_with($c,'LU')) return ['code'=>'AR','name'=>'Argentina','flag'=>'🇦🇷'];
    if(str_starts_with($c,'CX')) return ['code'=>'UY','name'=>'Uruguai','flag'=>'🇺🇾'];
    if(str_starts_with($c,'CE')) return ['code'=>'CL','name'=>'Chile','flag'=>'🇨🇱'];
    if(str_starts_with($c,'CT')) return ['code'=>'PT','name'=>'Portugal','flag'=>'🇵🇹'];
    if(str_starts_with($c,'EA')) return ['code'=>'ES','name'=>'Espanha','flag'=>'🇪🇸'];
    if(preg_match('/^(G|M|2E)/',$c)) return ['code'=>'GB','name'=>'Reino Unido','flag'=>'🇬🇧'];
    if(str_starts_with($c,'F')) return ['code'=>'FR','name'=>'França','flag'=>'🇫🇷'];
    if(str_starts_with($c,'DL')) return ['code'=>'DE','name'=>'Alemanha','flag'=>'🇩🇪'];
    if(str_starts_with($c,'I')) return ['code'=>'IT','name'=>'Itália','flag'=>'🇮🇹'];
    if(str_starts_with($c,'JA')) return ['code'=>'JP','name'=>'Japão','flag'=>'🇯🇵'];

    $fallback=country_from_xlxd_csv($c);
    if($fallback!==null) return $fallback;

    return ['code'=>'','name'=>'País não identificado','flag'=>'🌐'];
}
function user_lookup(string $call): array { static $db=null,$cache=[]; $call=norm_call($call); if(isset($cache[$call]))return $cache[$call]; $r=['name'=>'Não informado','location'=>'Não informada']; $p=cfg()['users_db']; if(class_exists('SQLite3')&&is_readable($p)){try{$db??=new SQLite3($p,SQLITE3_OPEN_READONLY);$s=$db->prepare('SELECT name, city_state FROM users WHERE callsign=:c LIMIT 1');$s->bindValue(':c',$call,SQLITE3_TEXT);$x=$s->execute();if($row=$x->fetchArray(SQLITE3_ASSOC)){$r['name']=trim((string)($row['name']??''))?:'Não informado';$r['location']=trim((string)($row['city_state']??''))?:'Não informada';}}catch(Throwable $e){}}return $cache[$call]=$r; }
function tail_file(string $p,int $bytes=4194304): string { if(!is_readable($p))return ''; $f=@fopen($p,'rb'); if(!$f)return ''; fseek($f,0,SEEK_END);$n=ftell($f);$s=max(0,$n-$bytes);fseek($f,$s);$d=stream_get_contents($f)?:'';fclose($f);if($s>0&&($q=strpos($d,"\n"))!==false)$d=substr($d,$q+1);return $d; }
function parse_any_time(string $line): int { if(preg_match('/^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2})([+\-]\d{4})?/',$line,$m)){ $t=strtotime($m[1].($m[2]??''));if($t!==false)return $t;} if(preg_match('/^(\d{1,2})\s+(\w+),\s+(\d{2}:\d{2}:\d{2})/',$line,$m)){ $d=DateTime::createFromFormat('j M Y H:i:s',$m[1].' '.$m[2].' '.date('Y').' '.$m[3]);if($d){$t=$d->getTimestamp();if($t>time()+86400){$d->modify('-1 year');$t=$d->getTimestamp();}return $t;}}return time(); }
/* XLX_XML_COMPLETE_SNAPSHOT_V1 — XLXD rewrites this file in place. */
function xlx_xml_snapshot_complete(string $raw): bool {
    // XLXD's historical format has spaces in section names and multiple roots;
    // a normal XML parser cannot validate it. Check the exact section envelope.
    if (!preg_match('/<([^<>\r\n]+)linked nodes>(.*?)<\/\1linked nodes>/s', $raw, $nodes, PREG_OFFSET_CAPTURE)) {
        return false;
    }
    $prefix = preg_quote($nodes[1][0], '/');
    if (!preg_match('/<' . $prefix . 'heard users>(.*?)<\/' . $prefix . 'heard users>\s*\z/s', $raw, $users, PREG_OFFSET_CAPTURE)) {
        return false;
    }
    if ($users[0][1] < $nodes[0][1] + strlen($nodes[0][0])) return false;
    foreach ([[$nodes[2][0], 'NODE'], [$users[1][0], 'STATION']] as [$section, $tag]) {
        $opened = substr_count($section, '<' . $tag . '>');
        $closed = substr_count($section, '</' . $tag . '>');
        if ($opened !== $closed) return false;
    }
    return true;
}

function xlx_read_complete_xml(string $path): string {
    static $snapshots = [];
    if (isset($snapshots[$path])) return $snapshots[$path];
    for ($attempt = 0; $attempt < 4; ++$attempt) {
        $raw = @file_get_contents($path);
        if (is_string($raw) && xlx_xml_snapshot_complete($raw)) {
            return $snapshots[$path] = $raw;
        }
        if ($attempt < 3) usleep(25000);
    }
    // status.php already handles exceptions by returning its last valid cache.
    // Do not cache a transient partial read as a successful empty station list.
    throw new RuntimeException('xlxd_xml_snapshot_unavailable');
}

function node_blocks(string $raw): array { preg_match_all('/<NODE>(.*?)<\/NODE>/si',$raw,$m); return $m[1]??[]; }
function tag_value(string $block,string $tag): string { return preg_match('/<'.preg_quote($tag,'/').'>\s*(.*?)\s*<\/'.preg_quote($tag,'/').'>/si',$block,$m)?html_entity_decode(trim(strip_tags($m[1])),ENT_QUOTES|ENT_XML1,'UTF-8'):''; }
function parse_xml_connections(): array { $raw=xlx_read_complete_xml(cfg()['xml_path']); $out=[];foreach(node_blocks($raw) as $b){$callRaw=tag_value($b,'Callsign');[$call,$suffix]=split_call_suffix($callRaw);if(!$call)continue;$protocol=protocol_label(tag_value($b,'Protocol'));$rawModule=trim(tag_value($b,'LinkedModule'));$module=$rawModule!==''?strtoupper(substr($rawModule,0,1)):'?';if($module==='?'&&$protocol==='DMR')$module='C';$ct=strtotime(tag_value($b,'ConnectTime'))?:0;$lt=strtotime(tag_value($b,'LastHeardTime'))?:0;$u=user_lookup($call);$country=country_for_call($call);$out[]=['callsign'=>$call,'suffix'=>$suffix,'name'=>$u['name'],'location'=>$u['location'],'country'=>$country,'module'=>$module,'protocol'=>$protocol,'connected_at'=>$ct,'last_activity'=>$lt,'qrz'=>qrz_url($call),'via'=>tag_value($b,'Via'),'peer'=>tag_value($b,'Peer'),'ip'=>tag_value($b,'IP')];}usort($out,fn($a,$b)=>$b['connected_at']<=>$a['connected_at']);return $out; }
function xlxd_self_addresses(): array {
    /*
     * O instalador autoritativo grava o endereço do XLXD no ExecStart.
     * Ler a unit local evita DNS/chamada externa e permite distinguir nós
     * internos do próprio refletor de estações remotas.
     */
    static $addresses = null;

    if ($addresses !== null) {
        return $addresses;
    }

    $addresses = [];

    foreach ([
        '/etc/systemd/system/xlxd.service',
        '/lib/systemd/system/xlxd.service',
        '/usr/lib/systemd/system/xlxd.service',
    ] as $path) {
        if (!is_readable($path)) {
            continue;
        }

        $raw = @file_get_contents($path);

        if (
            $raw !== false
            && preg_match(
                '/^\\s*ExecStart=.*?\\s+XLX[A-Z0-9]{3}\\s+([^\\s]+)\\s+[^\\s]+/mi',
                $raw,
                $match
            )
        ) {
            $ip = trim((string)($match[1] ?? ''));

            if (filter_var($ip, FILTER_VALIDATE_IP)) {
                $addresses[$ip] = true;
            }
        }
    }

    return array_keys($addresses);
}

function public_connections(
    array $connections,
    array $selfAddresses
): array {
    $selfIndex = [];

    foreach ($selfAddresses as $address) {
        $address = trim((string)$address);

        if (filter_var($address, FILTER_VALIDATE_IP)) {
            $selfIndex[$address] = true;
        }
    }

    $visible = array_values(
        array_filter(
            $connections,
            static function (array $connection) use ($selfIndex): bool {
                $protocol = strtoupper(
                    protocol_key((string)($connection['protocol'] ?? ''))
                );
                $ip = trim((string)($connection['ip'] ?? ''));
                $via = trim((string)($connection['via'] ?? ''));
                $peer = trim((string)($connection['peer'] ?? ''));

                $syntheticSelfDextra =
                    $protocol === 'D-STAR/DEXTRA'
                    && $ip !== ''
                    && isset($selfIndex[$ip])
                    && $via === ''
                    && $peer === '';

                return !$syntheticSelfDextra;
            }
        )
    );

    return canonical_connections($visible);
}

function canonical_connections(array $connections): array {
    /*
     * A lista XML do XLXD pode conter mais de um NODE para a mesma
     * identidade/protocolo/módulo durante reconexões. Para a lista pública
     * de conectados, mantém apenas a sessão canônica mais recentemente ativa.
     *
     * O chamador que precisa correlacionar TX com endpoints deve conservar
     * a lista bruta separadamente.
     */
    $best = [];

    foreach ($connections as $connection) {
        $directoryCall = trim((string)($connection['directory_callsign'] ?? ''));
        $call = norm_call(
            $directoryCall !== ''
                ? $directoryCall
                : (string)($connection['callsign'] ?? '')
        );

        if ($call === '') {
            continue;
        }

        $suffix = strtoupper(trim((string)($connection['suffix'] ?? '')));
        $protocol = strtoupper(trim((string)($connection['protocol'] ?? '')));
        $module = strtoupper(trim((string)($connection['module'] ?? '')));
        $key = implode('|', [$call, $suffix, $protocol, $module]);

        if (!isset($best[$key])) {
            $best[$key] = $connection;
            continue;
        }

        $current = $best[$key];
        $activity = (int)($connection['last_activity'] ?? 0);
        $currentActivity = (int)($current['last_activity'] ?? 0);
        $connected = (int)($connection['connected_at'] ?? 0);
        $currentConnected = (int)($current['connected_at'] ?? 0);

        if (
            $activity > $currentActivity
            || (
                $activity === $currentActivity
                && $connected > $currentConnected
            )
        ) {
            $best[$key] = $connection;
        }
    }

    $out = array_values($best);

    usort(
        $out,
        static fn(array $a, array $b): int =>
            ((int)($b['connected_at'] ?? 0))
            <=>
            ((int)($a['connected_at'] ?? 0))
    );

    return $out;
}
function candidate_protocol(
    array $connections,
    string $call,
    string $suffix,
    string $module,
    array $recent,
    int $streamTime
): string {
    /*
     * V32.1
     *
     * Quando um indicativo possui conexões simultâneas DMR e
     * C4FM/YSF no módulo C, usa a conexão cuja última atividade
     * estiver mais próxima do início da transmissão.
     */

    $candidates = [];

    foreach ($connections as $connection) {
        if (($connection['callsign'] ?? '') !== $call) {
            continue;
        }

        if (($connection['module'] ?? '') !== $module) {
            continue;
        }

        $connectionSuffix = strtoupper(
            trim((string)($connection['suffix'] ?? ''))
        );

        if (
            $suffix !== ''
            && $connectionSuffix !== ''
            && $connectionSuffix !== $suffix
        ) {
            continue;
        }

        $protocol = trim(
            (string)($connection['protocol'] ?? '')
        );

        if (
            $protocol === ''
            || $protocol === 'Não identificado'
            || $protocol === 'C4FM ou DMR'
        ) {
            continue;
        }

        $lastActivity = (int)(
            $connection['last_activity'] ?? 0
        );

        $distance = $lastActivity > 0
            ? abs($streamTime - $lastActivity)
            : PHP_INT_MAX;

        $candidates[] = [
            'protocol' => $protocol,
            'distance' => $distance,
            'activity' => $lastActivity,
        ];
    }

    if ($candidates !== []) {
        usort(
            $candidates,
            static function (array $a, array $b): int {
                if ($a['distance'] === $b['distance']) {
                    return $b['activity'] <=> $a['activity'];
                }

                return $a['distance'] <=> $b['distance'];
            }
        );

        /*
         * Aceita diferença de até quinze minutos entre o horário
         * registrado no XML e a abertura do stream no log.
         */
        if ($candidates[0]['distance'] <= 900) {
            return $candidates[0]['protocol'];
        }

        $unique = [];

        foreach ($candidates as $candidate) {
            $unique[$candidate['protocol']] = true;
        }

        if (count($unique) === 1) {
            return array_key_first($unique);
        }
    }

    /*
     * Fallback para transmissões antigas ou quando o XML não
     * contém uma atividade suficientemente próxima.
     */
    foreach ([
        $call . '|' . $suffix . '|' . $module,
        $call . '||' . $module,
        $call . '|' . $suffix . '|*',
        $call . '||*',
    ] as $key) {
        if (!empty($recent[$key])) {
            return $recent[$key];
        }
    }

    if ($module === 'B') {
        return 'APRS / D-PRS';
    }

    if ($module === 'C') {
        return 'C4FM ou DMR';
    }

    if ($module === 'E') {
        return 'D-STAR Echo';
    }

    return 'Não identificado';
}

function mask_ip(string $ip): string {
    if(filter_var($ip,FILTER_VALIDATE_IP,FILTER_FLAG_IPV4)){
        $parts=explode('.',$ip); return $parts[0].'.'.$parts[1].'.x.x';
    }
    if(filter_var($ip,FILTER_VALIDATE_IP,FILTER_FLAG_IPV6)){
        $parts=explode(':',$ip); return implode(':',array_slice($parts,0,3)).':…';
    }
    return '';
}
function connection_origin_label(array $c): string {
    $via=trim((string)($c['via']??'')); $peer=trim((string)($c['peer']??''));
    if($via!=='' && $via!=='-') return $via;
    if($peer!=='' && $peer!=='-') return $peer;
    return trim((string)($c['callsign']??''));
}
function match_tx_connection(
    array $connections,
    string $call,
    string $suffix,
    string $module,
    string $protocol,
    int $ts
): array {
    /*
     * XLXMODERN_GATEWAY_EXATO_V14C
     *
     * REGRA:
     *
     * O client informado pelo evento do XLXD
     * é a origem primária desta transmissão.
     *
     * Nunca escolhe uma conexão pertencente
     * a OUTRO indicativo apenas porque ela:
     *
     * - está no mesmo módulo;
     * - usa protocolo semelhante;
     * - teve atividade em horário próximo.
     *
     * O STATION / Via node continua sendo
     * aplicado posteriormente para separar:
     *
     *   operador real != gateway
     */

    $call=norm_call($call);

    $suffix=strtoupper(
        trim($suffix)
    );

    $module=strtoupper(
        substr(
            trim($module),
            0,
            1
        )
    );

    if(
        $call===''
        || $module===''
    ){
        return [
            'gateway'=>'Não identificado',
            'via'=>'',
            'peer'=>'',
            'endpoint_ip'=>'',
            'origin_match'=>'indisponível',
            'identity_confidence'=>'none',
            'identity_evidence'=>'none'
        ];
    }

    /*
     * Se não encontrarmos a conexão completa,
     * ainda sabemos quem o próprio log chamou
     * de client.
     */
    $result=[
        'gateway'=>$call,
        'via'=>'',
        'peer'=>'',
        'endpoint_ip'=>'',
        'origin_match'=>'log-client',
        'identity_confidence'=>'network',
        'identity_evidence'=>'xlxd-log-client'
    ];

    $best=null;
    $bestScore=PHP_INT_MIN;

    foreach(
        $connections as $c
    ){
        $connectionCall=norm_call(
            (string)(
                $c['callsign']
                ?? ''
            )
        );

        /*
         * FUNDAMENTAL:
         * outro indicativo nunca participa.
         */
        if(
            $connectionCall!==$call
        ){
            continue;
        }

        $connectionModule=strtoupper(
            substr(
                trim(
                    (string)(
                        $c['module']
                        ?? ''
                    )
                ),
                0,
                1
            )
        );

        if(
            $connectionModule!==$module
        ){
            continue;
        }

        $connectionSuffix=strtoupper(
            trim(
                (string)(
                    $c['suffix']
                    ?? ''
                )
            )
        );

        /*
         * Se ambos possuem sufixo explícito,
         * eles precisam ser iguais.
         */
        if(
            $suffix!==''
            && $connectionSuffix!==''
            && $connectionSuffix!==$suffix
        ){
            continue;
        }

        $score=100;

        if(
            $suffix!==''
            && $connectionSuffix===$suffix
        ){
            $score+=40;
        }

        $connectionProtocol=trim(
            (string)(
                $c['protocol']
                ?? ''
            )
        );

        if(
            $protocol!==''
            && $protocol!=='Não identificado'
            && $connectionProtocol===$protocol
        ){
            $score+=30;
        }

        $lastActivity=(int)(
            $c['last_activity']
            ?? 0
        );

        if($lastActivity>0){

            $age=abs(
                $ts-$lastActivity
            );

            if($age<=5){
                $score+=30;

            } elseif($age<=30){
                $score+=20;

            } elseif($age<=120){
                $score+=8;
            }
        }

        if(
            $best===null
            || $score>$bestScore
        ){
            $best=$c;
            $bestScore=$score;
        }
    }

    /*
     * Não existe conexão correspondente.
     *
     * Mantém o client registrado pelo log,
     * em vez de escolher outra pessoa.
     */
    if($best===null){
        return $result;
    }

    /*
     * Mesma conexão comprovada.
     *
     * Via e peer continuam disponíveis
     * como METADADOS, mas não substituem
     * o gateway.
     */
    $result['via']=(string)(
        $best['via']
        ?? ''
    );

    $result['peer']=(string)(
        $best['peer']
        ?? ''
    );

    $result['endpoint_ip']=mask_ip(
        (string)(
            $best['ip']
            ?? ''
        )
    );

    $result['origin_match']='exata';
    $result['identity_confidence']='connection';
    $result['identity_evidence']='xlxd-log+xml-connection';

    return $result;
}


/*
 * XLXMODERN — operador real de uma transmissão D-STAR.
 *
 * Log:
 *   client = gateway/nó
 *
 * XML:
 *   STATION  = operador
 *   Via node = gateway/nó
 */
function xlxmodern_dstar_station_index(): array {
    $path=cfg()['xml_path'];

    $raw=xlx_read_complete_xml($path);

    preg_match_all(
        '/<STATION>(.*?)<\/STATION>/si',
        $raw,
        $matches
    );

    $out=[];

    foreach($matches[1]??[] as $block){
        $stationRaw=trim(tag_value($block,'Callsign'));
        $viaRaw=trim(tag_value($block,'Via node'));
        $moduleRaw=trim(tag_value($block,'On module'));
        $heardRaw=trim(tag_value($block,'LastHeardTime'));

        if(
            $stationRaw===''
            || $viaRaw===''
            || $moduleRaw===''
            || $heardRaw===''
        ){
            continue;
        }

        $stationParts=preg_split(
            '/\s*\/\s*/',
            $stationRaw,
            2
        ) ?: [];

        $stationCall=norm_call(
            (string)($stationParts[0]??'')
        );

        [$gatewayCall,$gatewaySuffix]=split_call_suffix(
            $viaRaw
        );

        $module=strtoupper(
            substr($moduleRaw,0,1)
        );

        $heard=strtotime($heardRaw);

        if(
            $heard===false
            && preg_match(
                '/^[A-Za-z]+\s+(.+)$/',
                $heardRaw,
                $tm
            )
        ){
            $heard=strtotime($tm[1]);
        }

        if(
            $stationCall===''
            || $gatewayCall===''
            || $module===''
            || $heard===false
        ){
            continue;
        }

        $key=$gatewayCall.'|'.$module;

        $out[$key][]=[
            'callsign'=>$stationCall,
            'radio_suffix'=>strtoupper(trim((string)($stationParts[1]??''))),
            'gateway'=>$gatewayCall,
            'gateway_suffix'=>strtoupper(
                trim($gatewaySuffix)
            ),
            'module'=>$module,
            'heard_at'=>(int)$heard
        ];
    }

    return $out;
}

function xlxmodern_find_dstar_station(
    array $index,
    string $gateway,
    string $gatewaySuffix,
    string $module,
    int $startedAt,
    int $endedAt
): ?array {
    $gateway=norm_call($gateway);
    $gatewaySuffix=strtoupper(trim($gatewaySuffix));
    $module=strtoupper(trim($module));

    if(
        $gateway===''
        || $module===''
        || $startedAt<=0
    ){
        return null;
    }

    $items=$index[$gateway.'|'.$module]??[];

    if($items===[]) return null;

    $best=null;
    $bestScore=PHP_INT_MAX;

    foreach($items as $station){
        $xmlSuffix=strtoupper(
            trim((string)(
                $station['gateway_suffix']??''
            ))
        );

        if(
            $gatewaySuffix!==''
            && $xmlSuffix!==''
            && $gatewaySuffix!==$xmlSuffix
        ){
            continue;
        }

        $heard=(int)($station['heard_at']??0);

        if($heard<=0) continue;

        if($heard<$startedAt){
            $outside=$startedAt-$heard;
        }elseif($heard>$endedAt){
            $outside=$heard-$endedAt;
        }else{
            $outside=0;
        }

        /*
         * Margem para diferença entre LastHeardTime do XML
         * e Opening/Closing stream do log.
         */
        if($outside>30) continue;

        $score=
            ($outside*100000)
            +abs($heard-$endedAt);

        if($score<$bestScore){
            $bestScore=$score;
            $best=$station;
        }
    }

    return $best;
}


/*
 * XLXMODERN_STATION_STREAM_IDENTITY_V1
 *
 * Para protocolos que não são D-STAR:
 * só aceita STATION cuja atividade corresponda
 * praticamente ao mesmo instante do Opening stream.
 *
 * Isso evita atribuir o operador errado quando
 * várias pessoas usam o mesmo gateway/repetidora.
 */
function xlxmodern_find_stream_station(
    array $index,
    string $gateway,
    string $gatewaySuffix,
    string $module,
    int $startedAt
): ?array {
    $gateway=norm_call($gateway);
    $gatewaySuffix=strtoupper(trim($gatewaySuffix));
    $module=strtoupper(trim($module));

    if(
        $gateway===''
        || $module===''
        || $startedAt<=0
    ){
        return null;
    }

    $items=$index[$gateway.'|'.$module]??[];

    if($items===[]) return null;

    $best=null;
    $bestDistance=PHP_INT_MAX;
    $ambiguous=false;

    foreach($items as $station){
        $xmlSuffix=strtoupper(
            trim(
                (string)(
                    $station['gateway_suffix']??''
                )
            )
        );

        if(
            $gatewaySuffix!==''
            && $xmlSuffix!==''
            && $gatewaySuffix!==$xmlSuffix
        ){
            continue;
        }

        $heard=(int)($station['heard_at']??0);

        if($heard<=0) continue;

        /*
         * Nos dados reais do XLXMODERN:
         * LastHeardTime coincide com Opening stream.
         *
         * Permitimos somente 2 segundos de diferença.
         */
        $distance=abs($heard-$startedAt);

        if($distance>2) continue;

        if($distance<$bestDistance){
            $best=$station;
            $bestDistance=$distance;
            $ambiguous=false;
            continue;
        }

        if(
            $distance===$bestDistance
            && $best!==null
            && norm_call(
                (string)($best['callsign']??'')
            )!==norm_call(
                (string)($station['callsign']??'')
            )
        ){
            $ambiguous=true;
        }
    }

    if($ambiguous) return null;

    return $best;
}


/*
 * LIVE-028 — Match non-D-STAR STATION records by operator identity.
 * XML STATION is keyed by its Via node; Opening stream identifies the operator.
 * Require operator + module + LastHeardTime within two seconds. Reject ambiguity.
 */
function xlxmodern_station_operator_index(array $gatewayIndex): array {
    $index=[];
    foreach($gatewayIndex as $items){
        if(!is_array($items)) continue;
        foreach($items as $station){
            if(!is_array($station)) continue;
            $call=norm_call((string)($station['callsign']??''));
            $module=strtoupper(trim((string)($station['module']??'')));
            if($call===''||$module==='') continue;
            $index[$call.'|'.$module][]=$station;
        }
    }
    return $index;
}

function xlxmodern_find_stream_station_by_operator(
    array $index,
    string $operator,
    string $module,
    int $startedAt,
    string $protocol='',
    string $expectedGateway='',
    string $expectedGatewaySuffix=''
): ?array {
    $operator=norm_call($operator);
    $module=strtoupper(trim($module));
    $protocol=strtoupper(trim($protocol));
    $expectedGateway=norm_call($expectedGateway);
    $expectedGatewaySuffix=strtoupper(trim($expectedGatewaySuffix));
    $expectedRadioSuffix=str_contains($protocol,'YSF')
        ? 'YSF'
        : (str_contains($protocol,'DMR') ? 'DMR' : '');

    if($operator===''||$module===''||$startedAt<=0) return null;

    $items=$index[$operator.'|'.$module]??[];
    if(!is_array($items)||$items===[]) return null;

    $best=null;
    $bestDistance=PHP_INT_MAX;
    $bestIdentity='';
    $ambiguous=false;

    foreach($items as $station){
        if(!is_array($station)) continue;
        $radioSuffix=strtoupper(trim((string)($station['radio_suffix']??'')));
        if($expectedRadioSuffix!==''&&$radioSuffix!==$expectedRadioSuffix) continue;

        $gateway=norm_call((string)($station['gateway']??''));
        if($gateway===''||($expectedGateway!==''&&$gateway!==$expectedGateway)) continue;
        $gatewaySuffix=strtoupper(trim((string)($station['gateway_suffix']??'')));
        if($expectedGatewaySuffix!==''&&$gatewaySuffix!==''&&$gatewaySuffix!==$expectedGatewaySuffix) continue;

        $heard=(int)($station['heard_at']??0);
        if($heard<=0) continue;
        $distance=abs($heard-$startedAt);
        if($distance>2) continue;

        $identity=implode('|',[$gateway,$gatewaySuffix,$radioSuffix,(string)$heard]);

        if($distance<$bestDistance){
            $best=$station;
            $bestDistance=$distance;
            $bestIdentity=$identity;
            $ambiguous=false;
        }elseif($distance===$bestDistance&&$identity!==$bestIdentity){
            $ambiguous=true;
        }
    }

    return $ambiguous?null:$best;
}

function xlxmodern_apply_stream_station(
    array $tx,
    array $station
): array {
    $networkCall=norm_call(
        (string)($tx['callsign']??'')
    );

    $networkSuffix=strtoupper(
        trim((string)($tx['suffix']??''))
    );

    $tx=xlxmodern_apply_dstar_station(
        $tx,
        $station
    );

    if($networkCall!==''){
        $tx['network_callsign']=$networkCall;
    }

    if($networkSuffix!==''){
        $tx['network_suffix']=$networkSuffix;
    }

    $gatewaySuffix=strtoupper(
        trim(
            (string)(
                $station['gateway_suffix']??''
            )
        )
    );

    if($gatewaySuffix!==''){
        $tx['gateway_suffix']=$gatewaySuffix;
    }

    $tx['identity_source']='xlxd-station-stream';
    $tx['identity_confidence']='station-strict';
    $tx['identity_evidence']='xlxd-station+gateway+module+time';

    return $tx;
}

function xlxmodern_apply_dstar_station(
    array $tx,
    array $station
): array {
    $call=norm_call(
        (string)($station['callsign']??'')
    );

    if($call==='') return $tx;

    $user=user_lookup($call);

    $tx['callsign']=$call;
    $tx['suffix']='';
    $tx['name']=$user['name'];
    $tx['location']=$user['location'];
    $tx['country']=country_for_call($call);
    $tx['qrz']=qrz_url($call);

    $gateway=norm_call(
        (string)($station['gateway']??'')
    );

    if($gateway!==''){
        $tx['gateway']=$gateway;
    }

    $tx['identity_confidence']='station';
    $tx['identity_evidence']='xlxd-station+via-node+module+time';
    if(trim((string)($tx['identity_source']??''))===''){
        $tx['identity_source']='xlxd-station';
    }

    return $tx;
}


function history_log_lines(string $currentLog,int $bytes=4194304): array {
    $sources=[];
    $rotated=$currentLog.'.1.gz';

    if(is_readable($rotated)) $sources[]=['path'=>$rotated,'gzip'=>true];
    if(is_readable($currentLog)) $sources[]=['path'=>$currentLog,'gzip'=>false];

    /*
     * XLXMODERN_HISTORY_SORT_ONCE_V1
     *
     * Antes, parse_any_time() era executado repetidamente
     * dentro do comparador do usort().
     *
     * Agora cada linha tem seu timestamp calculado uma única
     * vez. A ordenação compara somente inteiros.
     */
    $rows=[];
    $seen=[];
    $sequence=0;

    foreach($sources as $source){
        $raw='';

        if($source['gzip']){
            $handle=@gzopen($source['path'],'rb');

            if($handle){
                while(!gzeof($handle)){
                    $chunk=gzread($handle,65536);

                    if($chunk===false) break;

                    $raw.=$chunk;

                    if(strlen($raw)>$bytes){
                        $raw=substr($raw,-$bytes);
                    }
                }

                gzclose($handle);
            }
        }else{
            $raw=tail_file($source['path'],$bytes);
        }

        foreach(preg_split('/\R/',$raw)?:[] as $line){
            if($line==='') continue;

            /*
             * XLXMODERN_HISTORY_RELEVANT_FILTER_V1
             *
             * active_and_history() somente interpreta estas
             * tres classes de evento. Linhas restantes nao
             * precisam de SHA1, parse de horario ou ordenacao.
             */
            if(
                stripos($line,'New client')===false
                && stripos(
                    $line,
                    'Opening stream on module'
                )===false
                && stripos(
                    $line,
                    'Closing stream of module'
                )===false
            ){
                continue;
            }


            $hash=sha1($line);

            if(isset($seen[$hash])) continue;

            $seen[$hash]=true;

            $rows[]=[
                'time'=>parse_any_time($line),
                'sequence'=>$sequence++,
                'line'=>$line
            ];
        }
    }

    /*
     * PHP 8 usa ordenação estável. sequence preserva
     * explicitamente a ordem original quando dois registros
     * possuem exatamente o mesmo timestamp.
     */
    usort(
        $rows,
        static function(array $a,array $b): int {
            $cmp=$a['time']<=>$b['time'];

            if($cmp!==0){
                return $cmp;
            }

            return $a['sequence']<=>$b['sequence'];
        }
    );

    $lines=[];

    foreach($rows as $row){
        $lines[]=$row['line'];
    }

    return $lines;
}

function active_and_history(array $connections, ?int $historyLimit = null, ?int $historySince = null): array {
    $lines=history_log_lines(cfg()['log_path']);
    $dstarStations=xlxmodern_dstar_station_index();
    $operatorStations=xlxmodern_station_operator_index($dstarStations);
    $active=[];
    $history=[];
    $recent=[];

    foreach($lines as $line){
        $ts=parse_any_time($line);

        if(preg_match('/New client\s+([A-Z0-9]+)(?:\s+([A-Z0-9]+))?.*?protocol\s+([A-Za-z0-9+_-]+)(?:.*?module\s+([A-Z]))?/i',$line,$m)){
            $call=norm_call($m[1]);
            $s=strtoupper(trim($m[2]??''));
            $mod=strtoupper(trim($m[4]??'?'));
            $lab=protocol_label($m[3]);
            if(($mod===''||$mod==='?')&&protocol_key($m[3])==='DMR') $mod='C';
            $recent[$call.'|'.$s.'|'.$mod]=$lab;
            $recent[$call.'||'.$mod]=$lab;
            $recent[$call.'|'.$s.'|*']=$lab;
            $recent[$call.'||*']=$lab;
        }

        /* XLXMODERN_LOG260_COMPAT_V2: parser compatível XLXD 2.5/2.6 */
        if(preg_match('/Opening stream on module\s+([A-Z])\s+for\s+(?:client\s+)?([A-Z0-9\/\-]+)(?:\s+((?!(?:on|via)\b)[A-Z0-9]+))?(?:\s*\/\s*[A-Z0-9+_-]+)?(?:\s+(?:on|via)\s+[A-Z0-9\/\-]+(?:\s+[A-Z0-9]+)?)?\s+with sid\s+(\d+)/i',$line,$m)){
            $mod=strtoupper($m[1]);
            $call=norm_call($m[2]);
            $s=strtoupper(trim($m[3]??''));
            $sid=(int)$m[4];
            $u=user_lookup($call);
            $protocol=candidate_protocol($connections,$call,$s,$mod,$recent,$ts);
            $origin=match_tx_connection($connections,$call,$s,$mod,$protocol,$ts);
            $networkGateway=''; $networkGatewaySuffix='';
            if(preg_match('/\\b(?:on|via)\\s+([A-Z0-9\\/-]+)(?:\\s+([A-Z0-9]+))?\\s+with sid\\s+\\d+/i',$line,$gm)){
                $networkGateway=norm_call((string)($gm[1]??''));
                $networkGatewaySuffix=strtoupper(trim((string)($gm[2]??'')));
            }
            $active[$mod]=array_merge([
                'key'=>$mod.':'.$sid.':'.$ts,
                'module'=>$mod,
                'stream_id'=>$sid,
                'callsign'=>$call,
                'suffix'=>$s,
                'name'=>$u['name'],
                'location'=>$u['location'],
                'country'=>country_for_call($call),
                'protocol'=>$protocol,
                'network_gateway'=>$networkGateway,
                'network_gateway_suffix'=>$networkGatewaySuffix,
                'started_at'=>$ts,
                'qrz'=>qrz_url($call),
                'state'=>'transmitting'
            ],$origin);
        }

        if(preg_match('/Closing stream of module\s+([A-Z])/i',$line,$m)){
            $mod=strtoupper($m[1]);
            if(isset($active[$mod])){
                $tx=$active[$mod];
                $tx['ended_at']=$ts;
                $tx['duration']=max(0,$ts-$tx['started_at']);
                $tx['state']='ended';

                if(
                    strpos(
                        (string)($tx['protocol']??''),
                        'D-STAR/'
                    )===0
                ){
                    /*
                     * D-STAR preservado exatamente como já estava.
                     */
                    $station=xlxmodern_find_dstar_station(
                        $dstarStations,
                        (string)($tx['callsign']??''),
                        (string)($tx['suffix']??''),
                        (string)($tx['module']??''),
                        (int)($tx['started_at']??0),
                        $ts
                    );

                    if($station!==null){
                        $tx=xlxmodern_apply_dstar_station(
                            $tx,
                            $station
                        );
                    }
                }else{
                    /*
                     * XLXMODERN_STATION_STREAM_HISTORY_V1
                     * C4FM/YSF, DMR e outros:
                     * casamento estrito pelo início do stream.
                     */
                    $station=xlxmodern_find_stream_station_by_operator(
                $operatorStations,
                (string)($tx['callsign']??''),
                (string)($tx['module']??''),
                (int)($tx['started_at']??0),
                (string)($tx['protocol']??''),
                (string)($tx['network_gateway']??''),
                (string)($tx['network_gateway_suffix']??'')
            );

                    if($station!==null){
                        $tx=xlxmodern_apply_stream_station(
                            $tx,
                            $station
                        );
                    }
                }

                // LastHeardTime must fall inside this transmission. The identity
                // matcher can otherwise accept nearby stations for gateway display.
                $radioSuffix=(string)($station['radio_suffix']??'');
                $heardAt=(int)($station['heard_at']??0);
                if(
                    $heardAt>0
                    && $heardAt>=(int)$tx['started_at']
                    && $heardAt<=$ts
                    && preg_match('/^[A-Z0-9][A-Z0-9+_ -]{0,3}$/D',$radioSuffix)
                ){
                    $tx['radio_suffix']=$radioSuffix;
                }

                /*
                 * XLX_BRIDGE_BLIP_V1 — a YSF burst of up to 2 s relayed by another
                 * node under someone else's callsign is a bridge echo, not a TX.
                 */
                $bridgeBlip=$tx['duration']<=2
                    && !empty($tx['via_gateway'])
                    && str_contains(strtoupper((string)($tx['protocol']??'')),'YSF')
                    && (string)($tx['network_gateway']??'')!==(string)($tx['callsign']??'');

                if(!$bridgeBlip) $history[]=$tx;
                unset($active[$mod]);
            }
        }
    }

    foreach($active as $m=>$tx){
        if(time()-$tx['started_at']>600){
            unset($active[$m]);
            continue;
        }

        if(
            strpos(
                (string)($tx['protocol']??''),
                'D-STAR/'
            )===0
        ){
            /*
             * D-STAR preservado exatamente como já estava.
             */
            $station=xlxmodern_find_dstar_station(
                $dstarStations,
                (string)($tx['callsign']??''),
                (string)($tx['suffix']??''),
                (string)($tx['module']??''),
                (int)($tx['started_at']??0),
                time()
            );

            if($station!==null){
                $active[$m]=xlxmodern_apply_dstar_station(
                    $tx,
                    $station
                );
            }
        }else{
            /*
             * XLXMODERN_STATION_STREAM_ACTIVE_V1
             */
            $station=xlxmodern_find_stream_station_by_operator(
                $operatorStations,
                (string)($tx['callsign']??''),
                (string)($tx['module']??''),
                (int)($tx['started_at']??0),
                (string)($tx['protocol']??''),
                (string)($tx['network_gateway']??''),
                (string)($tx['network_gateway_suffix']??'')
            );

            if($station!==null){
                $active[$m]=xlxmodern_apply_stream_station(
                    $tx,
                    $station
                );
            }
        }
    }

    $unique=[];
    foreach($history as $tx){
        $key=implode('|',[
            (string)($tx['module']??''),
            (string)($tx['stream_id']??''),
            (string)($tx['callsign']??''),
            (string)($tx['started_at']??''),
            (string)($tx['ended_at']??'')
        ]);
        $unique[$key]=$tx;
    }

    $history=array_values($unique);
    usort($history,fn($a,$b)=>$b['started_at']<=>$a['started_at']);

    if ($historySince !== null) {
        $history = array_values(
            array_filter(
                $history,
                static fn(array $tx): bool =>
                    (int)($tx['started_at'] ?? 0) >= $historySince
            )
        );
    }

    $limit = $historyLimit ?? (int)cfg()['history_limit'];
    $limit = max(1, min(5000, $limit));

    return [
        'active'=>$active,
        'history'=>array_slice($history,0,$limit)
    ];
}
function online_index(array $connections): array { $idx=[]; foreach($connections as $c){ $idx[$c['callsign']] = true; } return $idx; }
function detect_callinghome_url(): string {
    return 'http://xlxapi.rlx.lu/api.php';
}
function parse_reflectors_payload(string $raw): array {
    $items=[];
    preg_match_all('/<reflector>(.*?)<\/reflector>/si',$raw,$m);

    foreach($m[1]??[] as $block){
        $pick=static function(string $tag) use($block): string {
            return preg_match('/<'.preg_quote($tag,'/').'>(.*?)<\/'.preg_quote($tag,'/').'>/si',$block,$x)
                ? trim(strip_tags(html_entity_decode($x[1],ENT_QUOTES|ENT_XML1,'UTF-8')))
                : '';
        };

        $last=(int)$pick('lastcontact');
        $items[]=[
            'name'=>$pick('name'),
            'country'=>$pick('country'),
            'status'=>$last<(time()-1800)?'Offline':'Online',
            'comment'=>$pick('comment'),
            'dashboardurl'=>$pick('dashboardurl')
        ];
    }

    return $items;
}

function read_reflectors_cache(string $cacheFile,int $maxAge): array {
    if(!is_readable($cacheFile)) return [];
    $mtime=@filemtime($cacheFile);
    if($mtime===false || (time()-$mtime)>$maxAge) return [];

    $raw=@file_get_contents($cacheFile);
    if($raw===false || $raw==='') return [];

    $items=json_decode($raw,true);
    return is_array($items)?$items:[];
}

function write_reflectors_cache(string $cacheFile,array $items): void {
    $json=json_encode($items,JSON_UNESCAPED_UNICODE|JSON_UNESCAPED_SLASHES);
    if($json===false) return;

    $temp=$cacheFile.'.'.getmypid().'.tmp';
    if(@file_put_contents($temp,$json,LOCK_EX)===false) return;

    @chmod($temp,0640);
    if(!@rename($temp,$cacheFile)) @unlink($temp);
}

function fetch_reflectors(): array {
    $cacheFile=sys_get_temp_dir().'/xlxmodern_reflectors_cache_v1.json';
    $lockFile=sys_get_temp_dir().'/xlxmodern_reflectors_cache_v1.lock';
    $cacheTtl=60;

    $cached=read_reflectors_cache($cacheFile,$cacheTtl);
    if($cached!==[]) return $cached;

    $lock=@fopen($lockFile,'c');
    if($lock && @flock($lock,LOCK_EX)){
        $cached=read_reflectors_cache($cacheFile,$cacheTtl);
        if($cached!==[]){
            @flock($lock,LOCK_UN);
            @fclose($lock);
            return $cached;
        }

        $base=detect_callinghome_url();
        $url=rtrim($base,'?&').(str_contains($base,'?')?'&':'?').'do=GetReflectorList';
        $ctx=stream_context_create([
            'http'=>[
                'timeout'=>8,
                'user_agent'=>'XLXMODERN-Painel/6.1',
                'ignore_errors'=>true
            ],
            'ssl'=>[
                'verify_peer'=>true,
                'verify_peer_name'=>true
            ]
        ]);

        $raw=@file_get_contents($url,false,$ctx);
        $items=($raw!==false && trim($raw)!=='')
            ? parse_reflectors_payload($raw)
            : [];

        if($items!==[]) write_reflectors_cache($cacheFile,$items);

        @flock($lock,LOCK_UN);
        @fclose($lock);

        if($items!==[]) return $items;
    }elseif($lock){
        @fclose($lock);
    }

    $staleRaw=@file_get_contents($cacheFile);
    if($staleRaw!==false && $staleRaw!==''){
        $stale=json_decode($staleRaw,true);
        if(is_array($stale)) return $stale;
    }

    return [];
}

<?php
declare(strict_types=1);

header('Content-Type: application/json; charset=utf-8');
header('X-Content-Type-Options: nosniff');
header('Referrer-Policy: no-referrer');
header('Cache-Control: no-store');

const CACHE_DIR = '/var/cache/xlx-ham-weather';
const WEATHER_TTL = 600;
const SPACE_TTL = 300;
const MAX_BODY = 1048576;
const KP_MAX_AGE = 28800;       // 8 h: produto Kp tem cadencia de 3 h
const SFI_MAX_AGE = 129600;     // 36 h: fluxo F10.7 e tipicamente diario

function out(array $data, int $status = 200): never {
    http_response_code($status);
    $data['served_at'] = time();
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_INVALID_UTF8_SUBSTITUTE);
    exit;
}
function finiteFloat(mixed $v): ?float {
    if (!is_numeric($v)) return null;
    $f=(float)$v;
    return is_finite($f)?$f:null;
}
function cleanText(mixed $v, int $max=100): string {
    $s=trim((string)$v);
    $s=preg_replace('/[^\pL\pN .,_\-\/]/u','',$s)??'';
    return mb_substr($s,0,$max,'UTF-8');
}
function cleanHeader(string $name, int $max=100): string {
    return cleanText($_SERVER[$name]??'', $max);
}
function allowedHost(string $url): bool {
    $p=parse_url($url);
    if (!is_array($p)||($p['scheme']??'')!=='https') return false;
    return in_array(strtolower((string)($p['host']??'')), [
        'api.open-meteo.com',
        'geocoding-api.open-meteo.com',
        'brasilapi.com.br',
        'viacep.com.br',
        'services.swpc.noaa.gov',
        'ipwho.is'
    ], true);
}
function httpJson(string $url): ?array {
    if (!allowedHost($url)) return null;
    $body='';
    $ch=curl_init($url);
    if ($ch===false) return null;
    curl_setopt_array($ch,[
        CURLOPT_RETURNTRANSFER=>false,
        CURLOPT_FOLLOWLOCATION=>false,
        CURLOPT_CONNECTTIMEOUT=>5,
        CURLOPT_TIMEOUT=>12,
        CURLOPT_SSL_VERIFYPEER=>true,
        CURLOPT_SSL_VERIFYHOST=>2,
        CURLOPT_USERAGENT=>'XLX-Modern-HamWeather/3',
        CURLOPT_HTTPHEADER=>['Accept: application/json'],
        CURLOPT_WRITEFUNCTION=>static function($ch,string $chunk) use (&$body): int {
            if (strlen($body)+strlen($chunk)>MAX_BODY) return 0;
            $body.=$chunk;
            return strlen($chunk);
        }
    ]);
    if (defined('CURLOPT_PROTOCOLS')&&defined('CURLPROTO_HTTPS')) {
        curl_setopt($ch,CURLOPT_PROTOCOLS,CURLPROTO_HTTPS);
    }
    $ok=curl_exec($ch);
    $status=(int)curl_getinfo($ch,CURLINFO_RESPONSE_CODE);
    curl_close($ch);
    if ($ok===false||$status<200||$status>=300||$body==='') return null;
    $j=json_decode($body,true);
    return is_array($j)?$j:null;
}
function cacheRead(string $file,int $ttl): ?array {
    if (!is_file($file)||time()-(int)filemtime($file)>=$ttl) return null;
    $j=json_decode((string)@file_get_contents($file),true);
    return is_array($j)?$j:null;
}
function cacheWrite(string $file,array $data): void {
    $tmp=$file.'.tmp.'.getmypid();
    $j=json_encode($data,JSON_UNESCAPED_UNICODE|JSON_UNESCAPED_SLASHES);
    if (is_string($j)&&@file_put_contents($tmp,$j,LOCK_EX)!==false){
        @chmod($tmp,0640);
        @rename($tmp,$file);
    } else {
        @unlink($tmp);
    }
}
function validPublicIp(mixed $candidate): ?string {
    $ip=trim((string)$candidate);
    if ($ip==='') return null;
    $flags=FILTER_FLAG_NO_PRIV_RANGE|FILTER_FLAG_NO_RES_RANGE;
    return filter_var($ip,FILTER_VALIDATE_IP,$flags)!==false?$ip:null;
}
function publicVisitorIp(): array {
    // Se veio realmente pela Cloudflare, CF-Connecting-IP e a fonte canonica.
    $cf=validPublicIp($_SERVER['HTTP_CF_CONNECTING_IP']??'');
    if ($cf!==null) return ['ip'=>$cf,'source'=>'cf_connecting_ip'];

    // Se existe CF-Ray mas o CF-Connecting-IP foi removido, nao usamos REMOTE_ADDR:
    // nesse caso REMOTE_ADDR tende a ser um edge Cloudflare e nao o visitante.
    if (trim((string)($_SERVER['HTTP_CF_RAY']??''))!=='') {
        return ['ip'=>null,'source'=>'cloudflare_without_visitor_ip'];
    }

    // Acesso direto ao Apache (DNS sem proxy): REMOTE_ADDR e o visitante.
    $remote=validPublicIp($_SERVER['REMOTE_ADDR']??'');
    if ($remote!==null) return ['ip'=>$remote,'source'=>'remote_addr'];

    return ['ip'=>null,'source'=>'unavailable'];
}
function dashboardLocale(): string {
    $configFile = dirname(__DIR__) . '/config/site.php';
    if (!is_file($configFile)) {
        return 'en';
    }
    $site = require $configFile;
    $configured = strtolower(str_replace('_', '-', (string)($site['locale']['default'] ?? 'en')));
    return match ($configured) {
        'pt', 'pt-br' => 'pt-BR',
        'en' => 'en',
        'es' => 'es',
        'fr' => 'fr',
        'de' => 'de',
        'it' => 'it',
        default => 'en',
    };
}
function cepSearch(string $cep): array {
    $digits=preg_replace('/\\D+/','',$cep)??'';
    if(!preg_match('/^\\d{8}$/',$digits)) return [];
    $cacheFile=CACHE_DIR.'/cep_'.hash('sha256',$digits).'.json';
    $cached=cacheRead($cacheFile,86400);
    if($cached!==null&&is_array($cached['locations']??null)) return $cached['locations'];

    $data=httpJson('https://brasilapi.com.br/api/cep/v2/'.$digits);
    $lat=finiteFloat($data['location']['coordinates']['latitude']??null);
    $lon=finiteFloat($data['location']['coordinates']['longitude']??null);
    $city=cleanText($data['city']??'',80);
    $state=cleanText($data['state']??'',40);
    $out=[];

    if($city!==''&&$state!==''&&$lat!==null&&$lon!==null&&$lat>=-90&&$lat<=90&&$lon>=-180&&$lon<=180){
        $out[]=[
            'name'=>$city,
            'admin1'=>$state,
            'country'=>'Brasil',
            'country_code'=>'BR',
            'latitude'=>$lat,
            'longitude'=>$lon,
            'timezone'=>cleanText($data['timezoneName']??'America/Sao_Paulo',64),
            'postal_code'=>substr($digits,0,5).'-'.substr($digits,5,3)
        ];
    } else {
        // Fallback sem coordenadas: ViaCEP identifica município/UF e o Open-Meteo resolve o centro aproximado.
        $via=httpJson('https://viacep.com.br/ws/'.$digits.'/json/');
        $city=cleanText($via['localidade']??'',80);
        $state=cleanText($via['uf']??'',2);
        if($city!==''&&$state!==''&&empty($via['erro'])){
            $params=http_build_query([
                'name'=>$city.', '.$state,
                'count'=>8,
                'language'=>strtolower(substr(dashboardLocale(),0,2)),
                'format'=>'json',
                'countryCode'=>'BR'
            ]);
            $geo=httpJson('https://geocoding-api.open-meteo.com/v1/search?'.$params);
            foreach(($geo['results']??[]) as $row){
                if(!is_array($row)) continue;
                $gLat=finiteFloat($row['latitude']??null);
                $gLon=finiteFloat($row['longitude']??null);
                if($gLat===null||$gLon===null||$gLat < -90||$gLat > 90||$gLon < -180||$gLon > 180) continue;
                $out[]=[
                    'name'=>cleanText($row['name']??$city,80),
                    'admin1'=>cleanText($row['admin1']??$state,60),
                    'country'=>cleanText($row['country']??'Brasil',60),
                    'country_code'=>'BR',
                    'latitude'=>$gLat,
                    'longitude'=>$gLon,
                    'timezone'=>cleanText($row['timezone']??'America/Sao_Paulo',64),
                    'postal_code'=>substr($digits,0,5).'-'.substr($digits,5,3)
                ];
            }
        }
    }
    cacheWrite($cacheFile,['locations'=>$out]);
    return $out;
}
function geocodeSearch(string $query): array {
    $query=cleanText($query,100);
    if (mb_strlen($query,'UTF-8')<2) return [];
    if(preg_match('/^\\d{5}-?\\d{3}$/',$query)) return cepSearch($query);
    $cacheFile=CACHE_DIR.'/geocode_'.hash('sha256',mb_strtolower($query,'UTF-8')).'.json';
    $cached=cacheRead($cacheFile,86400);
    if($cached!==null&&is_array($cached['locations']??null)) return $cached['locations'];
    $params=http_build_query([
        'name'=>$query,
        'count'=>8,
        'language'=>strtolower(substr(dashboardLocale(),0,2)),
        'format'=>'json'
    ]);
    $data=httpJson('https://geocoding-api.open-meteo.com/v1/search?'.$params);
    $rows=is_array($data['results']??null)?$data['results']:[];
    $out=[];
    foreach($rows as $row){
        if(!is_array($row)) continue;
        $lat=finiteFloat($row['latitude']??null);
        $lon=finiteFloat($row['longitude']??null);
        if($lat===null||$lon===null||$lat < -90||$lat > 90||$lon < -180||$lon > 180) continue;
        $name=cleanText($row['name']??'',80);
        if($name==='') continue;
        $admin=cleanText($row['admin1']??'',60);
        $country=cleanText($row['country']??'',60);
        $countryCode=cleanText($row['country_code']??'',2);
        $out[]=[
            'name'=>$name,
            'admin1'=>$admin,
            'country'=>$country,
            'country_code'=>$countryCode,
            'latitude'=>$lat,
            'longitude'=>$lon,
            'timezone'=>cleanText($row['timezone']??'',64)
        ];
    }
    cacheWrite($cacheFile,['locations'=>$out]);
    return $out;
}
function ipFallback(): ?array {
    $v=publicVisitorIp();
    if (!is_string($v['ip']??null)) return null;
    $url='https://ipwho.is/'.rawurlencode($v['ip']).'?fields=success,country,country_code,region,region_code,city,latitude,longitude&lang='.rawurlencode(dashboardLocale());
    $g=httpJson($url);
    if (!is_array($g)||($g['success']??false)!==true) return null;
    $lat=finiteFloat($g['latitude']??null);
    $lon=finiteFloat($g['longitude']??null);
    if ($lat===null||$lon===null||$lat < -90||$lat > 90||$lon < -180||$lon > 180) return null;
    return [
        'lat'=>$lat,'lon'=>$lon,
        'city'=>cleanText($g['city']??''),
        'region'=>cleanText($g['region_code']??($g['region']??''),30),
        'country'=>cleanText($g['country_code']??($g['country']??''),20),
        'source'=>'ip_fallback',
        'ip_source'=>$v['source']
    ];
}
function location(): array {
    // 1) Coordenadas precisas opcionais do navegador.
    $lat=finiteFloat($_GET['lat']??null);
    $lon=finiteFloat($_GET['lon']??null);
    if ($lat!==null&&$lon!==null&&$lat>=-90&&$lat<=90&&$lon>=-180&&$lon<=180) {
        return [
            'ok'=>true,'lat'=>round($lat,4),'lon'=>round($lon,4),
            'cache_lat'=>round($lat,1),'cache_lon'=>round($lon,1),
            'city'=>cleanText($_GET['city']??''),
            'region'=>cleanText($_GET['region']??'',60),
            'country'=>cleanText($_GET['country']??'',60),
            'source'=>((string)($_GET['source']??'')==='geocoding'?'geocoding':'browser'),
            'ip_source'=>null
        ];
    }

    // 2) Coordenadas de geolocalizacao da Cloudflare, quando Managed Transform estiver ativo.
    $lat=finiteFloat($_SERVER['HTTP_CF_IPLATITUDE']??null);
    $lon=finiteFloat($_SERVER['HTTP_CF_IPLONGITUDE']??null);
    if ($lat!==null&&$lon!==null&&$lat>=-90&&$lat<=90&&$lon>=-180&&$lon<=180) {
        return [
            'ok'=>true,'lat'=>round($lat,4),'lon'=>round($lon,4),
            'cache_lat'=>round($lat,1),'cache_lon'=>round($lon,1),
            'city'=>cleanHeader('HTTP_CF_IPCITY'),
            'region'=>cleanHeader('HTTP_CF_REGION',30),
            'country'=>cleanHeader('HTTP_CF_IPCOUNTRY',8),
            'source'=>'cloudflare_ip','ip_source'=>'cloudflare_headers'
        ];
    }

    // 3) Fallback por IP real: CF-Connecting-IP ou REMOTE_ADDR quando o site esta direto.
    $g=ipFallback();
    if ($g!==null) {
        return [
            'ok'=>true,'lat'=>round($g['lat'],4),'lon'=>round($g['lon'],4),
            'cache_lat'=>round($g['lat'],1),'cache_lon'=>round($g['lon'],1),
            'city'=>$g['city'],'region'=>$g['region'],'country'=>$g['country'],
            'source'=>'ip_fallback','ip_source'=>$g['ip_source']
        ];
    }
    return ['ok'=>false,'needs_location'=>true,'ip_source'=>(publicVisitorIp()['source']??'unavailable')];
}
function weather(array $loc): ?array {
    $key=str_replace(['-','.'],['m','_'],(string)$loc['cache_lat']).'_'.str_replace(['-','.'],['m','_'],(string)$loc['cache_lon']);
    $file=CACHE_DIR.'/weather_'.$key.'.json';
    $cached=cacheRead($file,WEATHER_TTL);
    if($cached!==null) {
        return array_intersect_key($cached,array_flip([
            'updated_at','timezone','temperature','apparent_temperature','humidity',
            'pressure','wind_speed','wind_direction','wind_gust',
            'precipitation_probability','visibility_km','weather_code'
        ]));
    }

    $params=http_build_query([
        'latitude'=>$loc['lat'],
        'longitude'=>$loc['lon'],
        'current'=>'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,surface_pressure,wind_speed_10m,wind_direction_10m,wind_gusts_10m',
        'hourly'=>'precipitation_probability,visibility',
        'timezone'=>'auto',
        'forecast_days'=>1,
        'wind_speed_unit'=>'kmh'
    ]);
    $data=httpJson('https://api.open-meteo.com/v1/forecast?'.$params);
    if($data===null||!isset($data['current'])) return $cached;

    $c=$data['current'];
    $h=is_array($data['hourly']??null)?$data['hourly']:[];
    $idx=0;
    if(isset($h['time'])&&is_array($h['time'])){
        $now=strtotime((string)($c['time']??''))?:time();
        $best=PHP_INT_MAX;
        foreach($h['time'] as $i=>$t){
            $delta=abs((strtotime((string)$t)?:0)-$now);
            if($delta<$best){$best=$delta;$idx=(int)$i;}
        }
    }
    $hv=static fn(string $n)=>$h[$n][$idx]??null;
    $temp=finiteFloat($c['temperature_2m']??null);
    $rh=finiteFloat($c['relative_humidity_2m']??null);
    $pressure=finiteFloat($c['surface_pressure']??null);
    $wind=finiteFloat($c['wind_speed_10m']??null);
    $gust=finiteFloat($c['wind_gusts_10m']??null);

    $res=[
        'updated_at'=>$c['time']??null,
        'timezone'=>$data['timezone']??null,
        'temperature'=>$temp,
        'apparent_temperature'=>finiteFloat($c['apparent_temperature']??null),
        'humidity'=>$rh,
        'pressure'=>$pressure,
        'wind_speed'=>$wind,
        'wind_direction'=>finiteFloat($c['wind_direction_10m']??null),
        'wind_gust'=>$gust,
        'precipitation_probability'=>finiteFloat($hv('precipitation_probability')),
        'visibility_km'=>(($vv=finiteFloat($hv('visibility')))!==null?round($vv/1000,1):null),
        'weather_code'=>(int)($c['weather_code']??-1)
    ];
    cacheWrite($file,$res);
    return $res;
}
function isoTs(mixed $v): ?int {
    $s=trim((string)$v);
    if($s==='') return null;
    $ts=strtotime($s);
    return $ts===false?null:$ts;
}
function freshValue(?float $value, mixed $time, int $maxAge): array {
    $ts=isoTs($time);
    $age=$ts===null?null:max(0,time()-$ts);
    $fresh=$value!==null&&$ts!==null&&$age<=$maxAge;
    return ['value'=>$fresh?$value:null,'time'=>$fresh?(string)$time:null,'age_seconds'=>$age,'fresh'=>$fresh];
}
function currentScales(?array $raw): array {
    $sc=['R'=>0,'S'=>0,'G'=>0];
    if(!is_array($raw)) return $sc;
    $cur=$raw['0']??$raw[0]??$raw['current']??null;
    if(!is_array($cur)) return $sc;
    foreach(['R','S','G'] as $t){
        $v=$cur[$t]['Scale']??$cur[$t]['scale']??$cur[$t]??0;
        if(is_string($v)&&preg_match('/([0-5])/',$v,$m)) $v=$m[1];
        $sc[$t]=max(0,min(5,(int)$v));
    }
    return $sc;
}
function spaceWeather(): array {
    $file=CACHE_DIR.'/space_v3.json';
    $cached=cacheRead($file,SPACE_TTL);
    if($cached!==null) return $cached;

    $kpRaw=httpJson('https://services.swpc.noaa.gov/products/noaa-planetary-k-index.json');
    $sfiRaw=httpJson('https://services.swpc.noaa.gov/products/summary/10cm-flux.json');
    $scRaw=httpJson('https://services.swpc.noaa.gov/products/noaa-scales.json');

    // Kp: o produto atual retorna objetos associativos com chave "Kp" maiuscula.
    $kp=null;$kpTime=null;
    if(is_array($kpRaw)){
        for($i=count($kpRaw)-1;$i>=0;$i--){
            $r=$kpRaw[$i]??null;
            if(!is_array($r)) continue;
            foreach(['Kp','kp','kp_index','planetary_k_index','estimated_kp'] as $k){
                $f=finiteFloat($r[$k]??null);
                if($f!==null){
                    $kp=$f;
                    $kpTime=$r['time_tag']??$r['time']??null;
                    break 2;
                }
            }
        }
    }

    // SFI/F10.7: usar o endpoint summary atual, evitando o historico antigo.
    $sfi=null;$sfiTime=null;
    if(is_array($sfiRaw)){
        for($i=count($sfiRaw)-1;$i>=0;$i--){
            $r=$sfiRaw[$i]??null;
            if(!is_array($r)) continue;
            $f=finiteFloat($r['flux']??$r['f107']??null);
            if($f!==null){
                $sfi=$f;
                $sfiTime=$r['time_tag']??$r['time']??null;
                break;
            }
        }
    }

    $kpFresh=freshValue($kp,$kpTime,KP_MAX_AGE);
    $sfiFresh=freshValue($sfi,$sfiTime,SFI_MAX_AGE);
    $sc=currentScales($scRaw);

    $score=0;
    $known=0;
    if($sfiFresh['value']!==null){
        $known++;
        $v=$sfiFresh['value'];
        $score+=$v>=150?3:($v>=110?2:($v>=80?1:0));
    }
    if($kpFresh['value']!==null){
        $known++;
        $v=$kpFresh['value'];
        $score+=$v<=2?3:($v<=4?1:-2);
    }
    $score-=$sc['R']*2;

    $hf=$known===0?'indisponivel':($score>=5?'favoravel':($score>=2?'moderada':'desfavoravel'));
    $res=[
        'kp'=>$kpFresh['value'],
        'kp_time'=>$kpFresh['time'],
        'kp_age_seconds'=>$kpFresh['age_seconds'],
        'kp_fresh'=>$kpFresh['fresh'],
        'sfi'=>$sfiFresh['value'],
        'sfi_time'=>$sfiFresh['time'],
        'sfi_age_seconds'=>$sfiFresh['age_seconds'],
        'sfi_fresh'=>$sfiFresh['fresh'],
        'scales'=>$sc,
        'hf_estimate'=>$hf,
        'data_status'=>[
            'kp'=>$kpFresh['fresh']?'atual':($kp===null?'indisponivel':'antigo'),
            'sfi'=>$sfiFresh['fresh']?'atual':($sfi===null?'indisponivel':'antigo')
        ],
        'updated_at'=>gmdate(DATE_ATOM)
    ];
    cacheWrite($file,$res);
    return $res;
}

$search=cleanText($_GET['search']??'',100);
if($search!==''){
    if(mb_strlen($search,'UTF-8')<2){
        out(['ok'=>false,'locations'=>[],'error'=>'Informe pelo menos 2 caracteres.'],400);
    }
    $locations=geocodeSearch($search);
    out(['ok'=>true,'locations'=>$locations,'query'=>$search]);
}

$loc=location();

if(!($loc['ok']??false)){
    out([
        'ok'=>true,
        'needs_location'=>true,
        'location'=>null,
        'weather'=>null,
        'location_debug'=>['ip_source'=>$loc['ip_source']??'unavailable'],
        'privacy'=>'Nao foi possivel obter local aproximado automaticamente. A localizacao precisa continua opcional.'
    ]);
}

$w=weather($loc);
$source=$loc['source'];
$sourceLabel=match($source){
    'browser'=>'localizacao precisa do navegador',
    'geocoding'=>'cidade ou CEP selecionado (coordenada aproximada)',
    'cloudflare_ip'=>'Cloudflare IP',
    default=>'IP aproximado'
};

out([
    'ok'=>$w!==null,
    'needs_location'=>false,
    'location'=>[
        'city'=>$loc['city'],
        'region'=>$loc['region'],
        'country'=>$loc['country'],
        'latitude'=>$loc['lat'],
        'longitude'=>$loc['lon'],
        'source'=>$source,
        'source_label'=>$sourceLabel,
        'ip_source'=>$loc['ip_source']??null,
        'approximate'=>$source!=='browser'
    ],
    'weather'=>$w,
    'privacy'=>$source==='ip_fallback'
        ?'O IP foi usado somente para obter uma localizacao aproximada e nao e gravado pelo widget.'
        :'O IP nao e armazenado pelo widget.'
]);

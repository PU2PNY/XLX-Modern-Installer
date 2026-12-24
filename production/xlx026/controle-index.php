<?php
declare(strict_types=1);
const CTRL_VER='1.6.2';
const CFG='/etc/xlx026-control/config.php';
const STATE='/var/lib/xlx026-control';
const HELPER='/usr/local/sbin/xlx026-control-helper';
const BASE='https://xlx026.net';

header('X-Robots-Tag: noindex, nofollow, noarchive, nosnippet');
header('X-Frame-Options: DENY');
header('X-Content-Type-Options: nosniff');
header('Referrer-Policy: no-referrer');
header("Content-Security-Policy: default-src 'self'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'; object-src 'none'");
header('Cache-Control: no-store, no-cache, must-revalidate, max-age=0');
if(!is_file(CFG)){http_response_code(503);exit('Controle XLX026 indisponível.');}
$cfg=require CFG;
foreach(['username','password_hash','expected_core_sha','expected_core_version'] as $k){if(empty($cfg[$k])||!is_string($cfg[$k])){http_response_code(503);exit('Configuração inválida.');}}

session_name('XLX026CTRL');
session_set_cookie_params(['lifetime'=>0,'path'=>'/controle/','secure'=>true,'httponly'=>true,'samesite'=>'Strict']);
ini_set('session.use_strict_mode','1');ini_set('session.use_only_cookies','1');session_start();
function h(string $s):string{return htmlspecialchars($s,ENT_QUOTES|ENT_SUBSTITUTE,'UTF-8');}
function ip():string{return $_SERVER['REMOTE_ADDR']??'unknown';}
function csrf():string{if(empty($_SESSION['csrf']))$_SESSION['csrf']=bin2hex(random_bytes(32));return(string)$_SESSION['csrf'];}
function csrf_ok(string $v):bool{return isset($_SESSION['csrf'])&&hash_equals((string)$_SESSION['csrf'],$v);}
function auth():bool{if(($_SESSION['auth']??false)!==true)return false;$n=time();$l=(int)($_SESSION['last']??0);$b=(int)($_SESSION['born']??0);if(!$l||!$b||$n-$l>1200||$n-$b>28800){$_SESSION=[];session_destroy();return false;}$_SESSION['last']=$n;return true;}
function audit(string $e):void{@file_put_contents(STATE.'/audit.log',date('c').' ip='.ip().' event='.preg_replace('/[^A-Za-z0-9_.:-]/','_',$e)."\n",FILE_APPEND|LOCK_EX);}
function ratefile():string{return STATE.'/login-'.hash('sha256',ip()).'.json';}
function rate():array{$f=ratefile();$d=is_file($f)?json_decode((string)@file_get_contents($f),true):null;return is_array($d)?$d:['fails'=>0,'first'=>0,'locked'=>0];}
function fail_login():void{$s=rate();$n=time();if(empty($s['first'])||$n-(int)$s['first']>900)$s=['fails'=>0,'first'=>$n,'locked'=>0];$s['fails']=(int)$s['fails']+1;if($s['fails']>=5)$s['locked']=$n+900;@file_put_contents(ratefile(),json_encode($s),LOCK_EX);}
function runh(string $c,array $args=[]):array{
 $allowed=['ysf-vw-status','ysf-vw-set','status','listeners','logs','backups','restart','health-status','radioid-status','radioid-search','radioid-save','radioid-profile-save','radioid-delete','radioid-refresh','radioid-check','access-status','access-add-white','access-delete-white','access-add-black','access-delete-black','access-interlink-add','access-interlink-delete','soak-dashboard'];
 if(!in_array($c,$allowed,true))return[false,'',64];
 $cmd='/usr/bin/sudo -n '.escapeshellarg(HELPER).' '.escapeshellarg($c);
 foreach($args as $a)$cmd.=' '.escapeshellarg((string)$a);
 $o=[];$r=0;exec($cmd.' 2>&1',$o,$r);return[$r===0,implode("\n",$o),$r];
}
function streamh(string $c):never{
 $files=[
  'soak-export-events'=>['events.jsonl','application/x-ndjson'],
  'soak-export-samples'=>['samples.jsonl','application/x-ndjson'],
  'soak-export-report'=>['relatorio-soak15.md','text/markdown; charset=utf-8'],
  'soak-export-bundle'=>['xlx026-soak15.tar.gz','application/gzip']
 ];
 if(!isset($files[$c])){http_response_code(404);exit('Exportação não permitida.');}
 $cmd=['/usr/bin/sudo','-n',HELPER,$c];
 $spec=[0=>['pipe','r'],1=>['pipe','w'],2=>['pipe','w']];
 $proc=proc_open($cmd,$spec,$pipes);
 if(!is_resource($proc)){http_response_code(503);exit('Exportação indisponível.');}
 fclose($pipes[0]);
 [$name,$type]=$files[$c];
 header('Content-Type: '.$type);
 header('Content-Disposition: attachment; filename="'.$name.'"');
 header('Cache-Control: private, no-store, no-cache, must-revalidate');
 header('X-Content-Type-Options: nosniff');
 while(!feof($pipes[1])){
  $chunk=fread($pipes[1],65536);
  if($chunk===false||$chunk==='')break;
  echo $chunk;
  flush();
 }
 fclose($pipes[1]);
 $err=stream_get_contents($pipes[2]);fclose($pipes[2]);
 $rc=proc_close($proc);
 if($rc!==0&&!headers_sent()){http_response_code(500);echo 'Falha ao gerar exportação.';}
 exit;
}
function kv(string $s):array{$r=[];foreach(preg_split('/\R/',$s)?:[]as$l){if(str_contains($l,'=')){[$k,$v]=explode('=',$l,2);$r[trim($k)]=trim($v);}}return$r;}
function jr(string $c,array $args=[]):array{[$ok,$out,$rc]=runh($c,$args);$j=json_decode($out,true);return[$ok&&is_array($j),is_array($j)?$j:[],trim($out),$rc];}
function helper_reason(string $detail,string $fallback):string{
 $d=trim($detail);
 $map=[
  'Radio ID já pertence'=>'Este Radio ID já pertence a outro cadastro.',
  'Radio ID deve ter 7 dígitos'=>'O Radio ID deve ter 7 dígitos ou ficar vazio.',
  'indicativo original inválido'=>'O indicativo original é inválido.',
  'indicativo inválido'=>'O indicativo informado é inválido.',
  'cadastro original não foi localizado de forma única'=>'O cadastro selecionado não pôde ser identificado de forma única. Pesquise novamente e tente outra vez.',
  'indicativo já existe'=>'Este indicativo já possui cadastro. Pesquise o indicativo e edite o registro existente.',
  'nome, cidade, estado e país são obrigatórios'=>'Nome, cidade, estado e país são obrigatórios.',
  'campos não podem conter vírgulas'=>'Os campos não podem conter vírgulas ou quebras de linha.',
  'reconstrução SQL falhou'=>'A sincronização do banco SQL falhou. A base anterior foi restaurada automaticamente.',
  'novo banco SQL falhou na integridade'=>'O novo banco SQL não passou na verificação de integridade. A base anterior foi restaurada.',
  'estrutura do novo banco SQL é incompatível'=>'O novo banco SQL apresentou estrutura incompatível. A base anterior foi restaurada.',
  'gerador SQL tem formato inesperado'=>'O gerador SQL atual não é compatível com a sincronização segura. Nenhuma alteração foi mantida.',
  'outra operação de indicativos está em andamento'=>'Já existe outra operação de indicativos em andamento. Tente novamente após ela terminar.'
 ];
 foreach($map as $needle=>$message){if(stripos($d,$needle)!==false)return$message;}
 return$fallback;
}
function probe(string $url):array{$o=[];$r=0;exec('/usr/bin/curl --silent --show-error --location --connect-timeout 4 --max-time 8 --output - --write-out '.escapeshellarg("\n__C__:%{http_code}").' '.escapeshellarg($url).' 2>&1',$o,$r);$x=implode("\n",$o);$c=0;if(preg_match('/\n__C__:(\d{3})\s*$/',$x,$m)){$c=(int)$m[1];$x=preg_replace('/\n__C__:\d{3}\s*$/','',$x)??$x;}return[$c,$x,$r];}
function bytesv(int $b):string{if($b<1024)return$b.' B';if($b<1048576)return number_format($b/1024,1,',','.').' KB';return number_format($b/1048576,1,',','.').' MB';}
function radioid_api_lookup(string $call):array{
 $call=strtoupper(trim($call));
 if(!preg_match('/^[A-Z0-9]{3,8}$/',$call))return[false,[],'Indicativo inválido.'];
 $url='https://radioid.net/api/users?'.http_build_query(['callsign'=>$call,'callsign_sel'=>'=','page'=>1,'per_page'=>20]);
 $o=[];$r=0;
 $cmd='/usr/bin/curl --silent --show-error --location --connect-timeout 4 --max-time 10 --header '.escapeshellarg('Accept: application/json').' --user-agent '.escapeshellarg('XLX026-Admin/1.0 (+https://xlx026.net)').' '.escapeshellarg($url);
 exec($cmd.' 2>&1',$o,$r);
 if($r!==0)return[false,[],'Não foi possível consultar RadioID.net.'];
 $j=json_decode(implode("\n",$o),true);
 if(!is_array($j)||!isset($j['results'])||!is_array($j['results']))return[false,[],'Resposta inesperada da API RadioID.net.'];
 return[true,$j['results'],''];
}
/* RADIOID_API_V1 */
function posted(string $k,int $max=120):string{$v=trim((string)($_POST[$k]??''));return mb_substr($v,0,$max,'UTF-8');}

$msg='';$bad=false;$tests=[];$restart='';$radioRows=[];$radioSearchTerm='';$radioSearchField='callsign';$radioActionResult=[];$radioApiRows=[];$radioApiTerm='';$access=[];
if(isset($_GET['logout'])){audit('logout');$_SESSION=[];session_destroy();header('Location:/controle/');exit;}
if(!auth()){
 if($_SERVER['REQUEST_METHOD']==='POST'&&($_POST['action']??'')==='login'){
  $s=rate();$left=max(0,(int)($s['locked']??0)-time());
  if($left){$msg="Muitas tentativas. Aguarde {$left}s.";$bad=true;}
  else{$u=(string)($_POST['username']??'');$p=(string)($_POST['password']??'');if(hash_equals($cfg['username'],$u)&&password_verify($p,$cfg['password_hash'])){@unlink(ratefile());session_regenerate_id(true);$_SESSION=['auth'=>true,'born'=>time(),'last'=>time(),'csrf'=>bin2hex(random_bytes(32))];audit('login_ok');header('Location:/controle/');exit;}fail_login();usleep(500000);audit('login_fail');$msg='Usuário ou senha inválidos.';$bad=true;}
 }
 ?><!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex,nofollow,noarchive"><title>Controle XLX026</title><style>body{margin:0;background:#07111f;color:#e8f0ff;font:16px system-ui;display:grid;min-height:100vh;place-items:center}.b{width:min(92vw,430px);background:#0d1b2e;border:1px solid #294a74;border-radius:18px;padding:28px}.t{font-size:27px;font-weight:800}.m{color:#9fb3cf;margin:7px 0 22px}label{display:block;margin-top:13px}input{width:100%;box-sizing:border-box;padding:12px;margin-top:5px;border-radius:9px;border:1px solid #37577f;background:#07111f;color:#fff}button{width:100%;padding:12px;margin-top:18px;border:0;border-radius:9px;background:#1f6feb;color:#fff;font-weight:800}.e{padding:10px;background:#4b1d25;border-radius:8px}</style></head><body><main class="b"><div class="t">Controle XLX026</div><div class="m">Acesso restrito</div><?php if($msg):?><div class="e"><?=h($msg)?></div><?php endif;?><form method="post"><input type="hidden" name="action" value="login"><label>Usuário</label><input name="username" autocomplete="username" required autofocus><label>Senha</label><input type="password" name="password" autocomplete="current-password" required><button>Entrar</button></form><div class="m" style="margin-top:18px">XLX Modern · Controle v<?=h(CTRL_VER)?></div></main></body></html><?php exit;
}
$view=(string)($_GET['view']??'home');
if(!in_array($view,['home','health','access','radioid','soak'],true))$view='home';
if($view==='soak'&&isset($_GET['download'])){
 $downloads=['events'=>'soak-export-events','samples'=>'soak-export-samples','report'=>'soak-export-report','bundle'=>'soak-export-bundle'];
 $key=(string)$_GET['download'];
 if(!isset($downloads[$key])){http_response_code(400);exit('Exportação inválida.');}
 audit('soak_export_'.$key);
 streamh($downloads[$key]);
}

if($_SERVER['REQUEST_METHOD']==='POST'&&!isset($_GET['view'])){
 $postedAction=(string)($_POST['action']??'');
 if(str_starts_with($postedAction,'access-'))$view='access';
 elseif(str_starts_with($postedAction,'radioid'))$view='radioid';
}
if($_SERVER['REQUEST_METHOD']==='POST'){
 if(!csrf_ok((string)($_POST['csrf']??''))){http_response_code(400);audit('csrf_fail');exit('Requisição inválida.');}
 $a=(string)($_POST['action']??'');
 if($a==='ysf_vw_save'){
  $mode=(string)($_POST['ysf_vw']??'');
  if(!in_array($mode,['0','1'],true)||!password_verify((string)($_POST['vw_password']??''),$cfg['password_hash'])){
   $msg='Alteração do VW cancelada: senha ou opção inválida.';$bad=true;audit('ysf_vw_denied');
  }else{
   [$ok,$result]=jr('ysf-vw-set',[$mode]);
   $msg=$ok?($mode==='1'?'VW ativado entre estações YSF do mesmo módulo.':'VW desativado para novas transmissões; transmissões iniciadas podem terminar.'):'Não foi possível alterar o VW.';
   $bad=!$ok;audit($ok?'ysf_vw_saved':'ysf_vw_fail');
  }
 }

 if($a==='tests'){$tg=[['/ao-vivo',200,'h'],['/conectados',200,'h'],['/suporte',200,'h'],['/aprs-dprs',200,'h'],['/ranking',200,'h'],['/certificado',200,'h'],['/simulado-anatel/',200,'h'],['/refletores',200,'h'],['/api/status.php',200,'j'],['/api/live.php',200,'j'],['/api/mtr.php',400,'j']];foreach($tg as[$p,$e,$k]){[$c,$b]=probe(BASE.$p);$ok=$c===$e&&($k==='h'||is_array(json_decode($b,true)));$tests[]=[$p,$c,$e,$ok];}audit('tests');}
 if($a==='restart'){$p=(string)($_POST['restart_password']??'');$c=($_POST['confirm_restart']??'')==='yes';if(!$c||!password_verify($p,$cfg['password_hash'])){$msg='Reinício cancelado: confirmação ou senha inválida.';$bad=true;audit('restart_denied');}else{[$ok,$restart]=runh('restart');$msg=$ok?'XLXD reiniciado e validado com sucesso.':'Falha no reinício/validação.';$bad=!$ok;audit($ok?'restart_ok':'restart_fail');}}
 if(in_array($a,['access-add-white','access-delete-white','access-add-black','access-delete-black'],true)){
  $p=(string)($_POST['access_password']??'');$c=($_POST['confirm_access']??'')==='yes';$rule=strtoupper(posted('access_rule',9));
  if(!$c||!password_verify($p,$cfg['password_hash'])){$msg='Alteração cancelada: confirmação ou senha inválida.';$bad=true;audit('access_denied');}
  elseif($rule===''){$msg='Informe um indicativo ou prefixo.';$bad=true;}
  else{[$aok,$aj,$detail]=jr($a,[$rule]);if($aok){$access=$aj;$msg='Configuração de acesso salva. Ela será aplicada pelo XLXD no próximo reinício.';audit($a);}else{$msg='Não foi possível salvar: '.mb_substr($detail,0,140);$bad=true;audit('access_fail');}}
 }
 if(in_array($a,['access-interlink-add','access-interlink-delete'],true)){
  $p=(string)($_POST['access_password']??'');$c=($_POST['confirm_access']??'')==='yes';$call=strtoupper(posted('interlink_callsign',8));
  if(!$c||!password_verify($p,$cfg['password_hash'])){$msg='Alteração cancelada: confirmação ou senha inválida.';$bad=true;audit('interlink_denied');}
  elseif($call===''){$msg='Informe o indicativo do refletor remoto.';$bad=true;}
  else{$args=$a==='access-interlink-add'?[$call,posted('interlink_address',253),strtoupper(posted('interlink_modules',26))]:[$call];[$aok,$aj,$detail]=jr($a,$args);if($aok){$access=$aj;$msg='Interlink salvo. O XLXD usará a configuração no próximo reinício.';audit($a);}else{$msg='Não foi possível salvar: '.mb_substr($detail,0,140);$bad=true;audit('interlink_fail');}}
 }
 if($a==='radioid_api_search'){
  $radioApiTerm=strtoupper(posted('radio_api_term',12));
  if(!preg_match('/^[A-Z0-9]{3,8}$/',$radioApiTerm)){$msg='Informe um indicativo válido para consultar RadioID.net.';$bad=true;}
  else{
   $now=microtime(true);$last=(float)($_SESSION['radio_api_last']??0);
   if($now-$last<1.5){$msg='Aguarde um instante antes de repetir a consulta RadioID.net.';$bad=true;}
   else{$_SESSION['radio_api_last']=$now;[$rok,$radioApiRows,$reason]=radioid_api_lookup($radioApiTerm);if($rok){$_SESSION['radio_import_call']=$radioApiTerm;$_SESSION['radio_import_ids']=array_values(array_filter(array_map(static fn($r)=>strval($r['radio_id']??$r['id']??''),$radioApiRows),static fn($v)=>preg_match('/^[0-9]{7}$/',$v)));$msg=count($radioApiRows).' registro(s) encontrado(s) na API RadioID.net.';audit('radioid_api_search');}else{$msg=$reason;$bad=true;audit('radioid_api_search_fail');}}
  }
 }
 if($a==='radioid_api_import'){
  $id=posted('radio_import_id',12);$call=(string)($_SESSION['radio_import_call']??'');
  $ids=(array)($_SESSION['radio_import_ids']??[]);unset($_SESSION['radio_import_ids']);
  if(!preg_match('/^[0-9]{7}$/',$id)||!in_array($id,$ids,true)||!preg_match('/^[A-Z0-9]{3,8}$/',$call)){$msg='Consulta expirada. Pesquise novamente.';$bad=true;}
  else{
   [$valid,$official]=radioid_api_lookup($call);
   $matches=array_values(array_filter($official,static fn($r)=>is_array($r)&&strval($r['radio_id']??$r['id']??'')===$id&&strtoupper((string)($r['callsign']??''))===$call));
   if(!$valid||count($matches)!==1){$msg='RadioID não confirmou o registro. Nada foi gravado.';$bad=true;}
   else{
    $r=$matches[0];$fields=[$id,$call,trim((string)($r['fname']??$r['name']??'')),trim((string)($r['surname']??'')),trim((string)($r['city']??'')),trim((string)($r['state']??'')),trim((string)($r['country']??''))];
    $safe=true;foreach(array_slice($fields,2)as$v){if(mb_strlen($v)>80||str_contains($v,',')||preg_match('/[\r\n]/',$v))$safe=false;}
    if(!$safe||$fields[2]===''||$fields[4]===''||$fields[5]===''||$fields[6]===''){$msg='Dados oficiais incompletos para importação.';$bad=true;}
    else{
     [$verified,$data]=jr('radioid-search',['dmrid',$id]);
     $found=array_values(array_filter((array)($data['rows']??[]),static fn($x)=>strval($x['dmrid']??'')===$id));
     if(!$verified||count($found)>1){$msg='Não foi possível verificar duplicidade. Nada foi alterado.';$bad=true;}
     else{
      [$saved,$result,$detail]=jr('radioid-save',[$found?$id:'',$found?strtoupper((string)($found[0]['callsign']??'')):'',...$fields]);
      if($saved){[$profileOk]=jr('radioid-profile-save',[$id,$call]);$msg=$profileOk?'Cadastro e 17 campos oficiais salvos nas bases locais.':'Cadastro principal salvo; metadados adicionais pendentes por falha da API.';audit($profileOk?'radioid_api_import_full':'radioid_api_import_partial');}
      else{$msg=helper_reason($detail,'Falha na importação; base anterior preservada.');$bad=true;}
     }
    }
   }
  }
 }
 if($a==='radioid_search'){
  $radioSearchField=posted('radio_field',20);$radioSearchTerm=posted('radio_term',80);
  if(!in_array($radioSearchField,['callsign','dmrid','name','city','country'],true)||$radioSearchTerm===''){$msg='Informe um filtro e um termo de pesquisa.';$bad=true;}
  else{[$ok,$j]=jr('radioid-search',[$radioSearchField,$radioSearchTerm]);if($ok){$radioRows=is_array($j['rows']??null)?$j['rows']:[];$msg=count($radioRows).' registro(s) encontrado(s).';audit('radioid_search');}else{$msg='Não foi possível pesquisar a base RadioID.';$bad=true;audit('radioid_search_fail');}}
 }
 if($a==='radioid_save'){
  $args=[posted('orig_dmrid',10),posted('orig_callsign',12),posted('dmrid',10),strtoupper(posted('callsign',12)),posted('first_name',80),posted('last_name',80),posted('city',80),posted('state',80),posted('country',80)];
  [$ok,$j,$detail,$rc]=jr('radioid-save',$args);
  if($ok){$radioActionResult=$j;$msg=($j['action']??'')==='added'?'Registro RadioID adicionado e banco sincronizado.':'Registro RadioID atualizado e banco sincronizado.';$radioSearchField='callsign';$radioSearchTerm=$args[3];[$sok,$sj]=jr('radioid-search',[$radioSearchField,$radioSearchTerm]);if($sok)$radioRows=$sj['rows']??[];audit('radioid_save');}
  else{$msg=helper_reason($detail,'Não foi possível salvar. A base anterior foi preservada.');$bad=true;audit('radioid_save_fail');}
 }
 if($a==='radioid_delete'){
  $p=(string)($_POST['radio_password']??'');$c=($_POST['confirm_radio_delete']??'')==='yes';
  if(!$c||!password_verify($p,$cfg['password_hash'])){$msg='Exclusão cancelada: confirmação ou senha inválida.';$bad=true;audit('radioid_delete_denied');}
  else{[$ok,$j,$detail,$rc]=jr('radioid-delete',[posted('orig_dmrid',10),strtoupper(posted('orig_callsign',12))]);if($ok){$msg='Registro excluído e banco sincronizado com segurança.';audit('radioid_delete');}else{$msg=helper_reason($detail,'Não foi possível excluir. A base anterior foi preservada.');$bad=true;audit('radioid_delete_fail');}}
 }
 if($a==='radioid_refresh'){
  $p=(string)($_POST['radio_password']??'');$c=($_POST['confirm_radio_refresh']??'')==='yes';
  if(!$c||!password_verify($p,$cfg['password_hash'])){$msg='Atualização cancelada: confirmação ou senha inválida.';$bad=true;audit('radioid_refresh_denied');}
  else{[$ok,$j,$detail,$rc]=jr('radioid-refresh');if($ok){$radioActionResult=$j;$msg='Novo banco de indicativos criado, validado e publicado com segurança.';audit('radioid_refresh');}else{$msg=helper_reason($detail,'A atualização falhou. A base anterior foi restaurada automaticamente.');$bad=true;audit('radioid_refresh_fail');}}
 }
 if($a==='radioid_check'){[$ok,$j]=jr('radioid-check');$msg=$ok?'Integridade do banco de indicativos: OK.':'A verificação de integridade encontrou problema.';$bad=!$ok;audit($ok?'radioid_check':'radioid_check_fail');}
}
$s=$api=[];if($view==='home'){[$ok,$st]=runh('status');$s=kv($st);[$code,$body]=probe(BASE.'/api/status.php?history_hours=24&control=1');$api=json_decode($body,true);if(!is_array($api))$api=[];}
$ai=(array)($api['ai_monitor']??[]);
$aiConfigured=!empty($ai['configured']);
$aiConnected=!empty($ai['api_connected']);
$aiState=(string)($ai['state']??'ready');
$aiStateLabels=[
 'ready'=>'Preparada',
 'monitoring'=>'Monitoramento local ativo',
 'analyzing'=>'IA analisando',
 'recommendation'=>'IA recomendou',
 'ai_applied'=>'IA orientou ajuste',
 'error'=>'Falha de conexão',
];
$aiStateLabel=(string)($aiStateLabels[$aiState]??'Preparada');
$aiConnectionLabel=$aiConnected?'CONECTADA':($aiConfigured?'VERIFICAR':'NÃO CONFIGURADA');
$aiConnectionClass=$aiConnected?'ok':($aiConfigured?'warn':'bad');
$aiMessage=trim((string)($ai['message']??''));
$aiUpdated=(int)($ai['updated_at']??0);
$aiUpdatedText=$aiUpdated>0?date('d/m/Y H:i:s',$aiUpdated):'Sem atualização';
$aiAction=is_array($ai['last_action']??null)?$ai['last_action']:[];
$aiActionMessage=trim((string)($aiAction['message']??''));
$aiActionAt=(int)($aiAction['at']??0);
$aiActionText=$aiActionMessage!==''?$aiActionMessage:'Nenhuma ação da IA registrada.';
$aiActionTime=$aiActionAt>0?date('d/m/Y H:i:s',$aiActionAt):'—';
$listeners=$logs=$backups='';
$healthOk=$radioStatusOk=$accessOk=$vwOk=$soakOk=false;
$health=$radioStatus=$vwStatus=$soakData=[];
if($view==='home'){[, $listeners]=runh('listeners');[, $logs]=runh('logs');[, $backups]=runh('backups');}
if($view==='health'){[$healthOk,$health]=jr('health-status');}
if($view==='radioid'){[$radioStatusOk,$radioStatus]=jr('radioid-status');}
if($view==='access'){if(!$access){[$accessOk,$access]=jr('access-status');}else{$accessOk=true;}}
if(in_array($view,['home','health'],true)){[$vwOk,$vwStatus]=jr('ysf-vw-status');}
$soakWindow=(string)($_GET['window']??'24h');
if(!in_array($soakWindow,['24h','7d','15d'],true))$soakWindow='24h';
if($view==='soak'){[$soakOk,$soakData]=jr('soak-dashboard',[$soakWindow]);}
$token=csrf();
?><!doctype html><html lang="pt-BR"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex,nofollow,noarchive"><title>Controle XLX026</title><style>
*{box-sizing:border-box}body{margin:0;background:#07111f;color:#e8f0ff;font:15px system-ui}.w{max-width:1180px;margin:auto;padding:20px}.top{display:flex;justify-content:space-between;align-items:center}.title{font-size:28px;font-weight:850}.muted{color:#8fa6c4}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(150px,1fr));gap:12px;margin-top:18px}.c,.p{background:#0d1b2e;border:1px solid #27466f;border-radius:14px}.c{padding:15px}.v{font-size:22px;font-weight:850;margin-top:5px}.ok{color:#54d98c}.bad{color:#ff7a88}.warn{color:#f4cc62}.p{padding:18px;margin-top:14px}.p h2{margin:0 0 5px;font-size:19px}.sub{margin:0 0 16px;color:#8fa6c4}.section-head{display:flex;justify-content:space-between;align-items:flex-start;gap:12px;flex-wrap:wrap}.badge{padding:5px 9px;border-radius:999px;background:#123622;color:#54d98c;font-size:12px;font-weight:800}button,.btn{padding:10px 14px;border:0;border-radius:9px;background:#1f6feb;color:white;font-weight:750;text-decoration:none;cursor:pointer}.danger{background:#a83243}.secondary{background:#26435f}.good{background:#176f48}pre{white-space:pre-wrap;word-break:break-word;background:#07111f;border:1px solid #203a5f;border-radius:9px;padding:11px;max-height:300px;overflow:auto}.msg{padding:11px 13px;border-radius:9px;background:#123622;margin-top:14px}.msg.bad{background:#4b1d25;color:#ffd8de}.actions{display:flex;gap:10px;flex-wrap:wrap;align-items:center}table{width:100%;border-collapse:collapse}td,th{padding:8px;border-bottom:1px solid #203a5f;text-align:left;vertical-align:top}.table-wrap{overflow:auto}.restart input[type=password],.field,input,select{padding:10px;background:#07111f;color:#fff;border:1px solid #37577f;border-radius:8px;min-height:40px}.logout{color:#c8daf3}.foot{text-align:center;color:#7188a6;margin:20px}.radio-cards{display:grid;grid-template-columns:repeat(auto-fit,minmax(180px,1fr));gap:10px;margin:12px 0 16px}.radio-card{background:#091626;border:1px solid #203a5f;border-radius:11px;padding:12px}.radio-card strong{display:block;font-size:20px;margin-top:4px}.search-form{display:grid;grid-template-columns:180px 1fr auto;gap:9px;margin:12px 0}.search-form button{white-space:nowrap}.editbox{margin-top:8px}.editbox summary{cursor:pointer;color:#8fc4ff;font-weight:750}.form-grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;margin-top:12px}.form-grid label{font-size:12px;color:#9fb3cf}.form-grid input{width:100%;margin-top:4px}.wide{grid-column:1/-1}.maintenance{display:grid;grid-template-columns:repeat(auto-fit,minmax(280px,1fr));gap:12px;margin-top:16px}.mini{background:#091626;border:1px solid #203a5f;border-radius:11px;padding:14px}.mini h3{margin:0 0 7px}.mini p{color:#8fa6c4}.confirm{display:flex;gap:8px;align-items:flex-start;margin:10px 0;color:#cbd8e9}.confirm input{min-height:auto;margin-top:3px}.password{width:min(100%,300px)}details.new{margin-top:14px;border:1px solid #203a5f;border-radius:10px;padding:12px}details.new>summary{cursor:pointer;font-weight:800;color:#8fc4ff}
.health-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(170px,1fr));gap:10px;margin-top:14px}.health-card{background:#091626;border:1px solid #203a5f;border-radius:11px;padding:13px}.health-card strong{display:block;font-size:19px;margin-top:5px}.health-meta{font-size:12px;color:#8fa6c4;margin-top:5px}.health-table td:first-child{font-weight:750}.health-status-ok{color:#54d98c}.health-status-warn{color:#f4cc62}.health-status-bad{color:#ff7a88}
.ai-panel{border-color:#176c88;background:linear-gradient(135deg,#0c2031,#0b1829)}
.ai-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(190px,1fr));gap:10px;margin:14px 0}
.ai-card{background:#071826;border:1px solid #20516c;border-radius:11px;padding:13px;min-width:0}
.ai-card strong{display:block;font-size:18px;margin-top:5px;overflow-wrap:anywhere}
.ai-card small{display:block;color:#8fa6c4;margin-top:6px;line-height:1.35}
.ai-note{background:#081624;border:1px solid #203a5f;border-radius:11px;padding:13px;margin:12px 0}
.ai-note p{margin:6px 0 0;line-height:1.45}
.ai-badge-on{background:#0b4c46;color:#86f7df}
.ai-badge-off{background:#4b2f13;color:#ffd484}
.control-nav{display:flex;gap:8px;flex-wrap:wrap;margin:16px 0 4px;padding:8px;background:#091626;border:1px solid #203a5f;border-radius:12px}
.control-nav a{display:inline-flex;align-items:center;min-height:38px;padding:8px 12px;border-radius:9px;color:#cfe2fb;text-decoration:none;font-weight:800;border:1px solid transparent}
.control-nav a:hover{background:#10253b;border-color:#2f5275}
.control-nav a.active{background:#1f6feb;color:#fff;border-color:#5b9dff}
.soak-window{display:flex;gap:8px;flex-wrap:wrap;margin:10px 0 14px}.soak-window a{padding:8px 12px;border:1px solid #37577f;border-radius:9px;color:#cfe2fb;text-decoration:none;font-weight:750}.soak-window a.active{background:#1f6feb;color:#fff;border-color:#5b9dff}.soak-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(155px,1fr));gap:10px;margin:14px 0}.soak-card{background:#091626;border:1px solid #203a5f;border-radius:11px;padding:13px;min-width:0}.soak-card strong{display:block;font-size:21px;margin-top:5px;overflow-wrap:anywhere}.soak-card small{display:block;color:#8fa6c4;margin-top:4px}.soak-table{width:100%;border-collapse:collapse}.soak-table td,.soak-table th{padding:8px;border-bottom:1px solid #203a5f;text-align:left;vertical-align:top}.soak-events td:last-child{white-space:normal;min-width:300px;overflow-wrap:anywhere}.soak-details{margin-top:12px;border:1px solid #203a5f;border-radius:10px;padding:12px}.soak-details>summary{cursor:pointer;color:#8fc4ff;font-weight:800}.soak-downloads{display:flex;gap:8px;flex-wrap:wrap}.soak-note{font-size:12px;color:#8fa6c4;line-height:1.45;margin-top:10px}@media(max-width:720px){.w{padding:12px}.title{font-size:23px}.search-form{grid-template-columns:1fr}.form-grid{grid-template-columns:1fr}.hide-mobile{display:none}td,th{white-space:nowrap}.actions>*{flex:1}.actions button,.actions .btn{width:100%;text-align:center}}
</style></head><body><div class="w"><div class="top"><div><div class="title">Controle XLX026</div><div class="muted">Área técnica privada</div></div><a class="logout" href="?logout=1">Sair</a></div>
<nav class="control-nav" aria-label="Navegação do Controle">
<a class="<?=$view==='home'?'active':''?>" href="/controle/">Início</a>
<a class="<?=$view==='health'?'active':''?>" href="/controle/?view=health">Saúde Operacional</a>
<a class="<?=$view==='soak'?'active':''?>" href="/controle/?view=soak">Monitoramento 15 dias</a>
<a class="<?=$view==='access'?'active':''?>" href="/controle/?view=access">Controle de Acesso e Interlink</a>
<a class="<?=$view==='radioid'?'active':''?>" href="/controle/?view=radioid">Indicativos &amp; RadioID</a>
</nav>
<?php if($msg):?><div class="msg <?=$bad?'bad':''?>"><?=h($msg)?></div><?php endif;?>
<?php if($view==='home'):?>
<section class="p" id="ysf-vw"><div class="section-head"><div><h2>YSF · Voz larga (VW)</h2><p class="sub">VW entre estações YSF do mesmo módulo. Para conversar com DN, DMR ou D-STAR, use DN.</p></div><span class="badge"><?=($vwStatus['enabled']??false)?'ATIVADO':'DESATIVADO'?></span></div>
<?php if(!$vwOk||!($vwStatus['supported']??false)):?><p class="warn">O núcleo ainda não oferece suporte VW nesta instalação.</p><?php else:?>
<form method="post" class="actions"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="ysf_vw_save">
<label>VW <select name="ysf_vw" aria-label="Ativar voz larga YSF"><option value="0" <?=!($vwStatus['enabled']??false)?'selected':''?>>Desativado</option><option value="1" <?=($vwStatus['enabled']??false)?'selected':''?>>Ativado</option></select></label>
<input class="password" type="password" name="vw_password" placeholder="Confirme sua senha" aria-label="Confirme sua senha" required><button class="good">Salvar VW</button></form>
<p class="muted">A mudança vale para novas transmissões, sem reiniciar o servidor. Os dois rádios precisam aceitar VW.</p><?php endif;?></section>

<div class="grid"><div class="c"><div class="muted">XLXD</div><div class="v <?=($s['service']??'')==='active'?'ok':'bad'?>"><?=h($s['service']??'?')?></div></div><div class="c"><div class="muted">Core</div><div class="v"><?=h($s['version']??'?')?></div></div><div class="c"><div class="muted">PID</div><div class="v"><?=h($s['pid']??'?')?></div></div><div class="c"><div class="muted">Processos</div><div class="v"><?=h($s['processes']??'?')?></div></div><div class="c"><div class="muted">Conectados</div><div class="v"><?=h((string)($api['connected_count']??'?'))?></div></div><div class="c"><div class="muted">TX ativa</div><div class="v"><?=h((string)($api['active_count']??'?'))?></div></div></div>
<section class="p ai-panel" id="ia-server"><div class="section-head"><div><h2>IA do Servidor</h2><p class="sub">Status da conexão, estado atual e histórico da última ação registrada pela IA.</p></div><span class="badge <?=$aiConnected?'ai-badge-on':'ai-badge-off'?>"><?=$aiConnected?'OpenAI conectada':'Verificar conexão'?></span></div>
<div class="ai-grid">
<div class="ai-card"><span class="muted">Conexão OpenAI</span><strong class="<?=$aiConnectionClass?>"><?=h($aiConnectionLabel)?></strong><small>Credencial protegida no servidor</small></div>
<div class="ai-card"><span class="muted">Estado atual</span><strong><?=h($aiStateLabel)?></strong><small><?=h($aiMessage!==''?$aiMessage:'—')?></small></div>
<div class="ai-card"><span class="muted">Última atualização</span><strong><?=h($aiUpdatedText)?></strong><small>Estado sanitizado do monitor</small></div>
<div class="ai-card"><span class="muted">Última ação da IA</span><strong><?=h($aiActionText)?></strong><small><?=h($aiActionTime)?></small></div>
</div>
<div class="ai-note"><strong>Como usar</strong><p>O monitoramento contínuo é local. Quando a IA realmente analisar, recomendar ou orientar um ajuste, o resultado aparece aqui e no box TX.</p><?php if($aiState==='monitoring'):?><p class="muted">Supervisão local ativa e conexão com a API confirmada. Este estado não significa que uma análise completa ou correção tenha sido executada.</p><?php elseif($aiState==='analyzing'):?><p class="warn">Uma análise está em andamento. O resultado será exibido após a resposta completa.</p><?php elseif($aiState==='error'):?><p class="bad">A supervisão registrou falha de conexão. Consulte o estado e o horário da última atualização.</p><?php else:?><p class="muted">Nenhuma análise completa ou ação da IA foi registrada neste estado.</p><?php endif;?></div>
<div class="actions"><a class="btn" href="/controle/#ia-server">Atualizar estado</a><a class="btn secondary" href="/controle/?view=health">Ver saúde operacional</a></div>
</section>
<?php endif;?>
<?php if($view==='health'):?>
<section class="p" id="health"><div class="section-head"><div><h2>Saúde Operacional</h2><p class="sub">Diagnóstico por camadas do XLXD, protocolos, Interlink, CallingHome e transcoder. Somente leitura.</p></div><span class="badge">Health V2 · diagnóstico aprofundado</span></div>
<?php if(!$healthOk):?><div class="msg bad">Snapshot operacional indisponível.</div><?php else:$hx=(array)($health['xlxd']??[]);$hi=(array)($health['interlink_5m']??[]);$hcp=(array)($health['crossmode_peer_health']??[]);$hcross=(array)($hcp['crossmode']??[]);$hpeer=(array)($hcp['peer']??[]);$hc=(array)($health['callinghome']??[]);$ht=(array)($health['transcoder_15m']??[]);$hr=(array)($health['radioid_data']??[]);$hid=(array)($health['identity_health']??[]);$hs=(array)($health['stream_health']??[]);$hy=(array)($health['ysf_capabilities']??[]);$hyo=(array)($hy['observed_modes']??[]);$hym=(array)($hyo['modes']??[]);$hvd1=(array)($hym['0']??[]);$hdw=(array)($hym['1']??[]);$hvd2=(array)($hym['2']??[]);$hvw=(array)($hym['3']??[]);$hds=(array)($health['dstar_capabilities']??[]);$hdmr=(array)($health['dmr_capabilities']??[]);$hdmre=(array)($hdmr['embedded_monitor']??[]);$hdh=(array)($health['data_health']??[]);$hdhp=(array)($hdh['pipelines']??[]);$hf=(array)($health['flight_recorder']??[]);$hcm=(array)($health['capability_matrix']??[]);$ha=(array)($health['activity_15m']??[]);$hp=(array)($health['protocol_ports']??[]);$missing=array_keys(array_filter($hp,fn($x)=>!($x['listener']??false)));?>
<div class="health-grid">
<div class="health-card"><span class="muted">XLXD real</span><strong class="<?=($hx['ok']??false)?'health-status-ok':'health-status-bad'?>"><?=($hx['ok']??false)?'OK':'FALHA'?></strong><div class="health-meta">PID <?=h((string)($hx['pid']??'?'))?> · <?=h((string)($hx['sub']??'?'))?></div></div>
<div class="health-card"><span class="muted">CrossMode / Interlink</span><strong class="<?=($hcp['ok']??false)?'health-status-ok':'health-status-warn'?>"><?=h((string)(($hcross['label']??'—').' / '.($hpeer['label']??'—')))?></strong><div class="health-meta"><?=h((string)($hcross['backend']??'—'))?> · <?=($hcross['metric_kind']??'')==='packets'?'pacotes':'frames'?> <?=h((string)($hcross['frames']??'—'))?> · Peer ACK <?=h((string)($hpeer['ack']??0))?> / NACK <?=h((string)($hpeer['nack']??0))?></div></div><div class="health-card"><span class="muted">Interlink</span><strong class="<?=($hi['ok']??false)?'health-status-ok':'health-status-warn'?>"><?=($hi['ok']??false)?'OK':'ATENÇÃO'?></strong><div class="health-meta">ACK <?=h((string)($hi['ack']??0))?> · NACK <?=h((string)($hi['nack']??0))?> · tentativas <?=h((string)($hi['connect_attempts']??0))?></div></div>
<div class="health-card"><span class="muted">CallingHome + Identidade</span><strong class="<?=($hc['ok']??false)?'health-status-ok':'health-status-bad'?>"><?=($hc['ok']??false)?'OK':'FALHA'?></strong><div class="health-meta">timer <?=($hc['timer_active']??false)?'ativo':'inativo'?> · hash <?=($hc['hash_present']??false)?'presente':'ausente'?> · backup <?=($hc['identity_backup_ok']??false)?'protegido':'verificar'?></div></div>
<div class="health-card"><span class="muted">Identity Engine V2</span><strong class="<?=($hid['ok']??false)?'health-status-ok':'health-status-warn'?>"><?=($hid['ok']??false)?'OK':'ATENÇÃO'?></strong><div class="health-meta">STATION <?=h((string)($hid['station_resolved']??0))?>/<?=h((string)($hid['history_24h']??0))?> · RadioID <?=h((string)($hid['radioid_enrichment_pct']??0))?>% · DMR metadata <?=h((string)($hid['dmr_metadata_coverage_pct']??0))?>%</div></div><div class="health-card"><span class="muted">Transcoder</span><strong class="<?=(!($ht['service_active']??false)||($ht['degraded']??false))?'health-status-warn':'health-status-ok'?>"><?=!($ht['service_active']??false)?'INATIVO / CONFLITO':(($ht['degraded']??false)?'ATENÇÃO':(!empty($ht['samples'])?'OK':'ATIVO; SEM AMOSTRAS'))?></strong><div class="health-meta"><?=h((string)($ht['backend']??'—'))?> · <?php if(($ht['metric_kind']??'')==='packets'):?>pacotes <?=h((string)($ht['frames']??0))?> · perda <?=!empty($ht['samples'])?h(number_format(100*(float)($ht['failure_ratio']??0),2,',','.')).'%':'não medida'?><?php else:?>frames <?=h((string)($ht['frames']??0))?> · bad <?=!empty($ht['samples'])?h(number_format(100*(float)($ht['bad_ratio']??0),2,',','.')).'%':'não medido'?><?php endif;?> · últimos 15 min</div></div><div class="health-card"><span class="muted">Flight Recorder V2</span><strong class="<?=($hf['enabled']??false)?'health-status-ok':'health-status-warn'?>"><?=($hf['enabled']??false)?'ATIVO':'ATENÇÃO'?></strong><div class="health-meta">retenção <?=h((string)($hf['retention_days']??30))?> dias · incidentes <?=h((string)($hf['incidents']??0))?> · arquivos <?=h((string)($hf['files']??0))?></div></div>
<div class="health-card"><span class="muted">Listeners</span><strong class="<?=$missing?'health-status-bad':'health-status-ok'?>"><?=$missing?'VERIFICAR':'OK'?></strong><div class="health-meta"><?=$missing?h(implode(', ',$missing)):'todos os listeners esperados presentes'?></div></div>
<div class="health-card"><span class="muted">Data Health</span><strong class="<?=($hdh['state']??'warning')==='ok'?'health-status-ok':(($hdh['state']??'warning')==='failure'?'health-status-bad':'health-status-warn')?>"><?=h((string)($hdh['label']??'ATENÇÃO'))?></strong><div class="health-meta">DMR Data <?=h((string)(($hdhp['dmr_data']['label']??'—')))?> · DMR Meta <?=h((string)(($hdhp['dmr_meta']['label']??'—')))?> · YSF <?=h((string)(($hdhp['ysf_data']['label']??'—')))?> · APRS/D-PRS <?=h((string)(($hdhp['aprs_dprs']['label']??'—')))?></div></div><div class="health-card"><span class="muted">RadioID Data</span><strong class="<?=($hr['ok']??false)?'health-status-ok':'health-status-warn'?>"><?=($hr['ok']??false)?'OK':'VERIFICAR'?></strong><div class="health-meta"><?=h((string)($hr['detail']??'—'))?></div></div>
<div class="health-card"><span class="muted">DMR Capabilities</span><strong class="<?=($hdmr['ok']??false)?'health-status-ok':'health-status-warn'?>"><?=($hdmr['ok']??false)?'OK':'ATENÇÃO'?></strong><div class="health-meta">TS<?=h((string)($hdmr['radio']['slot']??'?'))?> · CC<?=h((string)($hdmr['radio']['color_code']??'?'))?> · TG 4001-4005 · GPS/LC <?=h((string)($hdmre['state_label']??'—'))?> · TA RX <?=h((string)($hdmre['ta_complete']??0))?> · MMDVM <?=h((string)($hdmr['mmdvm_config']['passive_monitor']['devices']??0))?></div></div><div class="health-card"><span class="muted">D-STAR Capabilities</span><strong class="<?=($hds['ok']??false)?'health-status-ok':'health-status-warn'?>"><?=($hds['ok']??false)?'OK':'ATENÇÃO'?></strong><div class="health-meta">DPlus/DExtra/DCS · slow data <?=($hds['slow_data']['passthrough']??false)?'OK':'—'?> · D-PRS <?=($hds['dprs_gps']['decode']??false)?'ativo':'inativo'?></div></div><div class="health-card"><span class="muted">YSF Capabilities</span><strong class="<?=($hy['ok']??false)?'health-status-ok':'health-status-warn'?>"><?=($hy['ok']??false)?'OK':'ATENÇÃO'?></strong><div class="health-meta">DG-ID <?=h((string)(($hy['dg_id']['detail']??'—')))?> · Wires-X <?=($hy['wires_x']['supported']??false)?'ativo':'não'?> · DN/VD2 ativo · VW <?=($hy['voice']['vw_voice_fr']??false)?'habilitado':'não habilitado'?></div></div><div class="health-card"><span class="muted">Eventos 15 min</span><strong><?=h((string)(($ha['dmr']??0)+($ha['ysf']??0)+($ha['dstar']??0)+($ha['imrs']??0)))?></strong><div class="health-meta">DMR <?=h((string)($ha['dmr']??0))?> · YSF <?=h((string)($ha['ysf']??0))?> · D-Star <?=h((string)($ha['dstar']??0))?> · IMRS <?=h((string)($ha['imrs']??0))?></div></div>
</div>
<div class="table-wrap" style="margin-top:14px"><table class="health-table"><tr><th>Camada</th><th>Resultado</th><th>Detalhe</th></tr><tr><td>Data Health</td><td class="<?=($hdh['state']??'warning')==='ok'?'ok':(($hdh['state']??'warning')==='failure'?'bad':'warn')?>"><?=h((string)($hdh['label']??'ATENÇÃO'))?></td><td><?=h((string)($hdh['detail']??'—'))?> · Histórico <?=h((string)(($hdhp['history']['rows']??0)))?> TX · Digital Lab <?=h((string)(($hdhp['digital_lab']['stations']??0)))?> estações · YSF <?=h((string)(($hdhp['ysf_data']['detail']??'—')))?></td></tr><tr><td>Interlink XLX</td><td class="<?=($hi['ok']??false)?'ok':'warn'?>"><?=($hi['ok']??false)?'OK':'ATENÇÃO'?></td><td><?=h((string)($hi['detail']??'—'))?> · Gatekeeper <?=h((string)($hi['gatekeeper_blocks']??0))?> <span class="muted">(bloqueios por política)</span></td></tr><tr><td>Identity Engine</td><td class="<?=($hid['ok']??false)?'ok':'warn'?>"><?=($hid['ok']??false)?'OK':'ATENÇÃO'?></td><td><?=h((string)($hid['detail']??'—'))?></td></tr><tr><td>DMR recursos</td><td class="<?=($hdmr['ok']??false)?'ok':'warn'?>"><?=($hdmr['ok']??false)?'OK':'ATENÇÃO'?></td><td>Group Call: <?=($hdmr['voice']['group_call']??false)?'sim':'não verificado'?> · Private Call: <?=($hdmr['voice']['private_call_forwarded']??false)?'encaminhado':'não encaminhado'?> · TA TX core: <?=h((string)($hdmr['talker_alias']['detail']??'não verificado'))?> · Embedded GPS/TA RX: <?=h((string)($hdmre['state_label']??'—'))?> (LC <?=h((string)($hdmre['embedded_valid']??0))?> · GPS <?=h((string)($hdmre['gps']??0))?> · TA <?=h((string)($hdmre['ta_complete']??0))?>) · Data Header/UDT: <?=($hdmre['active']??false)?'monitor ativo':'inativo'?> (headers <?=h((string)($hdmre['data_header_valid']??0))?>/<?=h((string)($hdmre['data_header_invalid']??0))?> · bursts <?=h((string)($hdmre['data_bursts']??0))?>) · CSBK RX: <?=h((string)($hdmre['by_type']['CSBK']['count']??0))?> observados · UDT NMEA: <?=h((string)($hdmre['data_header_by_udt_format']['NMEA']??0))?> headers observados (posição não decodificada por UDT) · UDT CRC RX: <?=(($hdmre['active']??false)&&($hdmre['udt_integrity']['enabled']??false))?'ativo':'não verificado'?> (válidos <?=h((string)($hdmre['udt_integrity']['crc_ok']??0))?> · falhas <?=h((string)($hdmre['udt_integrity']['crc_fail']??0))?> · incompletos <?=h((string)($hdmre['udt_integrity']['incomplete']??0))?>) · SMS: <?=($hdmr['native_data']['sms_decode']??false)?'decodificador ativo':'entrega não implementada'?> · APRS externo: <?=($hdmr['aprs']['external_bridge']??false)?'ativo':'inativo'?></td></tr><tr><td>D-STAR recursos</td><td class="<?=($hds['ok']??false)?'ok':'warn'?>"><?=($hds['ok']??false)?'OK':'ATENÇÃO'?></td><td>DV/slow data: <?=($hds['slow_data']['passthrough']??false)?'sim':'não'?> · D-PRS/GPS: <?=($hds['dprs_gps']['decode']??false)?'ativo':'inativo'?> · DV Fast Data: <?=($hds['images']['dv_fast_data']??false)?'sim':'não garantido'?> · DD: <?=($hds['dd_mode']['supported']??false)?'sim':'não'?></td></tr><tr><td>Keepalive</td><td><?=h((string)($ha['keepalive_timeout']??0))?></td><td>timeouts observados nos últimos 15 minutos</td></tr><tr><td>Stream Health</td><td class="<?=($hs['ok']??false)?'ok':'warn'?>"><?=($hs['ok']??false)?'OK':'ATENÇÃO'?></td><td><?=h((string)($hs['detail']??'—'))?></td></tr><tr><td>Streams</td><td><?=h((string)($ha['streams_open']??'—'))?> / <?=h((string)($ha['streams_close']??'—'))?></td><td>abertos / fechados no XLXD nos últimos 15 minutos</td></tr><tr><td>Flight Recorder</td><td class="<?=($hf['enabled']??false)?'ok':'warn'?>"><?=($hf['enabled']??false)?'ATIVO':'ATENÇÃO'?></td><td><?=h((string)($hf['latest']??'—'))?> · retenção <?=h((string)($hf['retention_days']??30))?> dias</td></tr><tr><td>Gerado</td><td colspan="2"><?=h((string)($health['generated_at']??'—'))?></td></tr></table><?php if(!empty($hs['protocols'])):?><div class="table-wrap" style="margin-top:10px"><table><tr><th>Protocolo</th><th>Listener</th><th>Conectados</th><th>TX 24h</th><th>Ciclos 1h</th><th>Stream ID</th><th>Estado</th></tr><?php foreach((array)$hs['protocols'] as $pn=>$pv):$lc=(array)($pv['lifecycle_1h']??[]);?><tr><td><?=h((string)$pn)?></td><td class="<?=($pv['listener_ok']??false)?'ok':'bad'?>"><?=($pv['listener_ok']??false)?'OK':'FALHA'?></td><td><?=h((string)($pv['connected_now']??0))?></td><td><?=h((string)($pv['tx_24h']??0))?></td><td><?=h((string)($lc['observed']??0))?></td><td class="<?=($lc['reuse_suspicious']??false)?'warn':'ok'?>"><?=($lc['reuse_suspicious']??false)?'REUSO SUSPEITO':'OK'?></td><td><?=h((string)($pv['status']??'—'))?></td></tr><?php endforeach;?></table></div><?php endif;?><?php if(!empty($hy)):?><div class="table-wrap" style="margin-top:10px"><table><tr><th>YSF/C4FM</th><th>Estado</th><th>Detalhe</th></tr><tr><td>DG-ID</td><td class="<?=($hy['dg_id']['supported']??false)?'ok':'warn'?>"><?=($hy['dg_id']['supported']??false)?'ATIVO':'NÃO'?></td><td><?=h((string)($hy['dg_id']['detail']??'—'))?> · trocas efetivadas no core (24h): <?=($hy['command_evidence']['available']??false)?h((string)array_sum((array)($hy['command_evidence']['dg_id']??[]))):'não medido'?></td></tr><tr><td>Wires-X</td><td class="<?=($hy['wires_x']['supported']??false)?'ok':'warn'?>"><?=($hy['wires_x']['supported']??false)?'ATIVO':'NÃO'?></td><td><?=h(implode(', ',(array)($hy['wires_x']['commands']??[])))?> · solicitações observadas (24h): <?=($hy['command_evidence']['available']??false)?h((string)array_sum((array)($hy['command_evidence']['wires_x']??[]))):'não medido'?> · resposta ao rádio não validada</td></tr><tr><td>VD Mode 1</td><td class="<?=($hy['voice']['vd1_native']??false)?'ok':'warn'?>"><?=($hy['voice']['vd1_native']??false)?'ATIVO (YSF)':(($hy['voice']['vd1_supported']??false)?'DESATIVADO':'OBSERVAÇÃO')?></td><td><?=($hy['voice']['vd1_native']??false)?'VD1 nativo somente entre clientes YSF do mesmo módulo; validação de rádio pendente':'Recepção passiva; encaminhamento VD1 não habilitado'?> · observado (acumulado) <?=h((string)($hvd1['frames']??0))?> frames</td></tr><tr><td>DN / VD Mode 2</td><td class="ok">ATIVO</td><td>Modo de voz YSF aceito pelo core e seguro para o fluxo atual · observado <?=h((string)($hvd2['frames']??0))?> frames</td></tr><tr><td>VW / Voice FR</td><td class="<?=($vwStatus['enabled']??false)?'ok':'warn'?>"><?=($vwStatus['enabled']??false)?'ATIVO (YSF)':'DESATIVADO'?></td><td>Chave na página Início · somente YSF/VW, sem conversão entre protocolos · áudio RF pendente de confirmação · observado (acumulado) <?=h((string)($hvw['frames']??0))?> frames</td></tr><tr><td>DW / Data FR</td><td class="warn">PARCIAL</td><td>Data FR é usado pelo Wires-X; encaminhamento genérico de imagens/dados ainda não implementado · observado <?=h((string)($hdw['frames']??0))?> frames</td></tr><tr><td>GPS YSF</td><td class="<?=($hy['data']['gps_rx_extract']??false)?'ok':'warn'?>"><?=($hy['data']['gps_rx_extract']??false)?'ATIVO':'PENDENTE'?></td><td><?=h((string)($hy['data']['detail']??'—'))?></td></tr></table></div><?php endif;?><?php if(!empty($hi['peers'])):?><div class="table-wrap" style="margin-top:10px"><table><tr><th>Peer XLX</th><th>Módulos</th><th>ACK</th><th>NACK</th><th>Tent./min</th><th>Status</th><th>Diagnóstico</th></tr><?php foreach((array)$hi['peers'] as $peer):?><tr><td><?=h((string)($peer['callsign']??'?'))?></td><td><?=h((string)($peer['modules']??'?'))?></td><td><?=h((string)($peer['ack']??0))?></td><td><?=h((string)($peer['nack']??0))?></td><td><?=h((string)($peer['attempts_per_minute']??0))?></td><td class="<?=($peer['ok']??false)?'ok':'warn'?>"><?=h((string)($peer['state_label']??(($peer['ok']??false)?'OK':'ATENÇÃO')))?></td><td><?=h((string)($peer['diagnosis']??'—'))?></td></tr><?php endforeach;?></table></div><?php endif;?>
</div>
<?php endif;?><?php if(!empty($hcm['items'])):?><div class="table-wrap" style="margin-top:14px"><table><tr><th>Recurso</th><th>Protocolo</th><th>Suportado</th><th>Configurado</th><th>Observado</th><th>Validado</th></tr><?php foreach((array)$hcm['items'] as $cm):?><tr><td><?=h((string)($cm['feature']??'?'))?></td><td><?=h((string)($cm['protocol']??'?'))?></td><?php foreach(['supported','configured','observed','validated'] as $ck):?><td class="<?=($cm[$ck]??false)?'ok':'warn'?>"><?=!isset($cm[$ck])?'NÃO MEDIDO':($cm[$ck]?'SIM':'NÃO')?></td><?php endforeach;?></tr><?php endforeach;?></table><p class="muted" style="margin-top:8px"><strong>Legenda:</strong> Suportado = existe no código/arquitetura · Configurado = habilitado no XLX026 · Observado = tráfego real visto · Validado = evidência operacional suficiente.</p></div><?php endif;?></section>
<?php endif;?>
<?php if($view==='home'):?>
<section class="p"><h2>Integridade e testes</h2><pre><?=h($s['sha']??'?')?></pre><div class="actions"><form method="post"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="tests"><button>Executar testes gerais</button></form><a class="btn" href="/controle/">Atualizar</a></div><?php if($tests):?><table><tr><th>Teste</th><th>HTTP</th><th>Esperado</th><th>Resultado</th></tr><?php foreach($tests as[$p,$c,$e,$o]):?><tr><td><?=h($p)?></td><td><?=$c?></td><td><?=$e?></td><td class="<?=$o?'ok':'bad'?>"><?=$o?'OK':'FALHOU'?></td></tr><?php endforeach;?></table><?php endif;?></section>
<?php endif;?>
<?php if($view==='soak'):?>
<?php
$sc=(array)($soakData['collection']??[]);$sp=(array)($soakData['progress']??[]);$sm=(array)($soakData['metrics']??[]);
$sl=(array)($soakData['latest']??[]);$ss=(array)($soakData['services']??[]);
$su=(array)($sl['udp']??[]);$sud=(array)($sl['counter_delta']['udp']??[]);$sudWindow=(array)($sm['udp_counter_deltas']??[]);
$si=(array)($sl['interfaces']??[]);$sid=(array)($sl['counter_delta']['interfaces']??[]);$sidWindow=(array)($sm['interface_counter_deltas']??[]);$sr=(array)($soakData['resources']??[]);$smem=(array)($sr['memory']??[]);$sdisk=(array)($sr['disk']??[]);
$catLabels=['transcoder_timeout'=>'Timeout de transcodificação','packet_stats'=>'Estatísticas de pacotes','transcoder_stats'=>'Métricas do transcoder','stream_open'=>'Abertura de stream','stream_close'=>'Fechamento de stream','keepalive_disconnect'=>'Keepalive/desconexão','monitor_socket'=>'Socket de monitor','network_buffer'=>'Buffer/rede','kernel'=>'Kernel','error_warning'=>'Erro/aviso','other'=>'Outros'];
?>
<section class="p" id="soak15">
<div class="section-head"><div><h2>Monitoramento XLX026 · SOAK de 15 dias</h2><p class="sub">Coleta passiva a cada 5 minutos. Não altera áudio, protocolos, serviços ou regras de transmissão.</p></div><span class="badge <?=($sc['timer_state']??'')==='active'?'':'ai-badge-off'?>"><?=($sc['timer_state']??'')==='active'?'COLETA ATIVA':'VERIFICAR COLETA'?></span></div>
<?php if(!$soakOk):?><div class="msg bad">Não foi possível ler os dados do SOAK. Verifique o coletor e as permissões do helper.</div>
<?php else:?>
<div class="soak-window" aria-label="Período dos dados">
<a class="<?=$soakWindow==='24h'?'active':''?>" href="/controle/?view=soak&amp;window=24h">Últimas 24 horas</a>
<a class="<?=$soakWindow==='7d'?'active':''?>" href="/controle/?view=soak&amp;window=7d">7 dias</a>
<a class="<?=$soakWindow==='15d'?'active':''?>" href="/controle/?view=soak&amp;window=15d">Todo o período · 15 dias</a>
</div>
<div class="soak-grid">
<div class="soak-card"><span class="muted">Progresso da coleta</span><strong><?=h((string)($sp['percent']??0))?>%</strong><small><?=h((string)($sp['samples_total']??0))?> / <?=h((string)($sp['expected_samples']??0))?> amostras previstas</small></div>
<div class="soak-card"><span class="muted">Eventos registrados</span><strong><?=number_format((int)($sp['events_window']??0),0,',','.')?></strong><small><?=h($soakWindow)?> · <?=number_format((int)($sp['events_total']??0),0,',','.')?> no total</small></div>
<div class="soak-card"><span class="muted">Timeouts AMBED/XOMBE</span><strong class="<?=((int)($sm['ambed_timeouts']??0))?'bad':'ok'?>"><?=number_format((int)($sm['ambed_timeouts']??0),0,',','.')?></strong><small>Timeout ou stream sem transcodificação</small></div>
<div class="soak-card"><span class="muted">Streams abertos</span><strong><?=number_format((int)($sm['stream_opens']??0),0,',','.')?></strong><small>Eventos identificados no journal</small></div><div class="soak-card"><span class="muted">Streams fechados</span><strong><?=number_format((int)($sm['stream_closes']??0),0,',','.')?></strong><small>Fechamentos identificados no journal</small></div>

<div class="soak-card"><span class="muted">Pacotes perdidos</span><strong class="<?=((int)($sm['packets_lost']??0))?'warn':'ok'?>"><?=number_format((int)($sm['packets_lost']??0),0,',','.')?></strong><small><?php if(($sm['packets_total']??0)>0):?>de <?=number_format((int)$sm['packets_total'],0,',','.')?> · <?=h(number_format((float)($sm['packet_loss_percent']??0),3,',','.'))?>%<?php else:?>sem contador explícito nesta janela<?php endif;?></small></div>
<div class="soak-card"><span class="muted">Falhas da API Live</span><strong class="<?=((int)($sm['api_failures']??0))?'bad':'ok'?>"><?=number_format((int)($sm['api_failures']??0),0,',','.')?></strong><small>Falhas nas amostras coletadas</small></div>
<div class="soak-card"><span class="muted">Keepalive/desconexões</span><strong><?=number_format((int)($sm['keepalive_disconnects']??0),0,',','.')?></strong><small>Eventos registrados, não necessariamente falha do core</small></div>
<div class="soak-card"><span class="muted">Reinícios de serviços</span><strong class="<?=array_sum((array)($sm['service_restart_deltas']??[]))?'warn':'ok'?>"><?=number_format(array_sum((array)($sm['service_restart_deltas']??[])),0,',','.')?></strong><small>Variação de NRestarts na janela</small></div>
<div class="soak-card"><span class="muted">Amostras com serviço indisponível</span><strong class="<?=array_sum((array)($sm['service_unhealthy_samples']??[]))?'bad':'ok'?>"><?=number_format(array_sum((array)($sm['service_unhealthy_samples']??[])),0,',','.')?></strong><small>Somatório por serviço na janela</small></div>
<div class="soak-card"><span class="muted">Sockets de monitor</span><strong><?=number_format((int)($sm['monitor_socket_events']??0),0,',','.')?></strong><small>Desconexões do observador</small></div>
</div>
<div class="soak-downloads">
<a class="btn good" href="/controle/?view=soak&amp;download=bundle">Baixar pacote completo (.tar.gz)</a>
<a class="btn secondary" href="/controle/?view=soak&amp;download=events">Baixar eventos (.jsonl)</a>
<a class="btn secondary" href="/controle/?view=soak&amp;download=samples">Baixar amostras (.jsonl)</a>
<a class="btn secondary" href="/controle/?view=soak&amp;download=report">Baixar último relatório (.md)</a>
<a class="btn" href="/controle/?view=soak&amp;window=<?=h($soakWindow)?>">Atualizar dados</a>
</div>
<p class="soak-note">Início: <?=h((string)($sc['start']??'—'))?> · Término previsto: <?=h((string)($sc['end']??'—'))?> · Última amostra: <?=h((string)($sp['last_sample']??'—'))?> · Timer: <?=h((string)($sc['timer_state']??'desconhecido'))?>. Os arquivos brutos podem conter indicativos e endereços IP; mantenha-os privados.</p>
<?php if(($sp['last_sample_age_seconds']??null)!==null&&(int)$sp['last_sample_age_seconds']>900):?><div class="msg bad">A última amostra está atrasada há <?=h((string)round(((int)$sp['last_sample_age_seconds'])/60))?> minutos. Verifique o timer.</div><?php endif;?>
<h3>Serviços monitorados</h3><div class="table-wrap"><table class="soak-table"><thead><tr><th>Serviço</th><th>Estado</th><th>PID</th><th>Reinícios</th><th>Resultado</th></tr></thead><tbody>
<?php foreach($ss as $unit=>$service):$active=($service['ActiveState']??'')==='active';?><tr><td><?=h((string)$unit)?></td><td class="<?=$active?'ok':'bad'?>"><?=h((string)($service['ActiveState']??'—'))?> / <?=h((string)($service['SubState']??'—'))?></td><td><?=h((string)($service['MainPID']??'—'))?></td><td><?=h((string)($service['NRestarts']??'—'))?></td><td><?=h((string)($service['Result']??'—'))?></td></tr><?php endforeach;?>
</tbody></table></div>
<h3>Rede e UDP · último intervalo</h3><div class="table-wrap"><table class="soak-table"><thead><tr><th>Contador UDP</th><th>Acumulado no kernel</th><th>Variação na última amostra</th><th>Soma na janela</th></tr></thead><tbody>
<?php foreach(['InErrors'=>'Erros de entrada','RcvbufErrors'=>'Erros de buffer RX','SndbufErrors'=>'Erros de buffer TX','NoPorts'=>'Pacotes sem porta UDP'] as $key=>$label):?><tr><td><?=h($label)?></td><td><?=h((string)($su[$key]??'—'))?></td><td class="<?=((int)($sud[$key]??0)>0)?'warn':'ok'?>"><?=h((string)($sud[$key]??'—'))?></td><td class="<?=((int)($sudWindow[$key]??0)>0)?'warn':'ok'?>"><?=h((string)($sudWindow[$key]??'—'))?></td></tr><?php endforeach;?>
</tbody></table></div>
<div class="table-wrap" style="margin-top:10px"><table class="soak-table"><thead><tr><th>Interface</th><th>RX errors</th><th>RX drops</th><th>TX errors</th><th>TX drops</th><th>RX err. janela</th><th>RX drop janela</th><th>TX err. janela</th><th>TX drop janela</th></tr></thead><tbody>
<?php foreach($si as $iface=>$vals):$d=(array)($sid[$iface]??[]);?><tr><td><?=h((string)$iface)?></td><?php foreach(['rx_errors','rx_dropped','tx_errors','tx_dropped'] as $key):?><td class="<?=((int)($d[$key]??0)>0)?'warn':'ok'?>"><?=h((string)($d[$key]??'—'))?> <span class="muted">(<?=h((string)($vals[$key]??'—'))?> total)</span></td><?php endforeach;?><?php $dw=(array)($sidWindow[$iface]??[]);foreach(['rx_errors','rx_dropped','tx_errors','tx_dropped'] as $key):?><td class="<?=((int)($dw[$key]??0)>0)?'warn':'ok'?>"><?=h((string)($dw[$key]??'—'))?></td><?php endforeach;?></tr><?php endforeach;?>
</tbody></table></div>
<h3>Recursos do servidor · última amostra</h3>
<div class="soak-grid">
<div class="soak-card"><span class="muted">Load average</span><strong><?=h((string)($sr['loadavg']??'—'))?></strong><small>1 / 5 / 15 minutos</small></div>
<div class="soak-card"><span class="muted">Memória</span><strong><?=h(bytesv((int)($smem['used_bytes']??0)))?></strong><small>Em uso · disponível <?=h(bytesv((int)($smem['available_bytes']??0)))?></small></div>
<div class="soak-card"><span class="muted">Disco raiz</span><strong><?=h((string)($sdisk['use_percent']??'—'))?></strong><small><?=h((string)($sdisk['used']??'—'))?> usados · <?=h((string)($sdisk['available']??'—'))?> disponíveis</small></div>
<div class="soak-card"><span class="muted">Uptime</span><strong><?=h((string)($sr['uptime']??'—'))?></strong></div>
</div>
<h3>Eventos por categoria</h3><div class="table-wrap"><table class="soak-table"><thead><tr><th>Categoria</th><th>Quantidade</th></tr></thead><tbody>
<?php foreach((array)($soakData['event_categories']??[]) as $cat=>$count):?><tr><td><?=h($catLabels[$cat]??(string)$cat)?></td><td><?=number_format((int)$count,0,',','.')?></td></tr><?php endforeach;?><?php if(empty($soakData['event_categories'])):?><tr><td colspan="2" class="ok">Nenhum evento relevante nesta janela.</td></tr><?php endif;?>
</tbody></table></div>
<h3>Eventos recentes</h3><div class="table-wrap"><table class="soak-table soak-events"><thead><tr><th>Data/hora</th><th>Origem</th><th>Categoria</th><th>Mensagem</th></tr></thead><tbody>
<?php foreach((array)($soakData['events_recent']??[]) as $event):$cat=(string)($event['category']??'other');?><tr><td><?=h((string)($event['time']??'—'))?></td><td><?=h((string)($event['unit']??'—'))?></td><td><?=h($catLabels[$cat]??$cat)?></td><td><?=h((string)($event['message']??''))?></td></tr><?php endforeach;?><?php if(empty($soakData['events_recent'])):?><tr><td colspan="4" class="ok">Nenhum evento nesta janela.</td></tr><?php endif;?>
</tbody></table></div>
<h3>Resumo diário</h3><div class="table-wrap"><table class="soak-table"><thead><tr><th>Dia</th><th>Amostras</th><th>Eventos</th><th>Timeouts</th><th>Pacotes perdidos</th></tr></thead><tbody>
<?php foreach((array)($soakData['daily']??[]) as $day):?><tr><td><?=h((string)($day['date']??'—'))?></td><td><?=h((string)($day['samples']??0))?></td><td><?=h((string)($day['events']??0))?></td><td><?=h((string)($day['timeouts']??0))?></td><td><?=h((string)($day['packets_lost']??0))?></td></tr><?php endforeach;?>
</tbody></table></div>
<details class="soak-details"><summary>Detalhes técnicos completos da última amostra</summary><pre><?=h(json_encode($sl,JSON_PRETTY_PRINT|JSON_UNESCAPED_SLASHES|JSON_UNESCAPED_UNICODE)?:'{}')?></pre></details>
<details class="soak-details"><summary>Histórico das últimas amostras (carga, API e rede)</summary><div class="table-wrap"><table class="soak-table"><thead><tr><th>Horário</th><th>Load 1 min</th><th>API Live</th><th>UDP InErrors (delta)</th><th>RX drops (delta)</th><th>XLXD</th></tr></thead><tbody><?php foreach(array_slice((array)($soakData['trend']??[]),-24) as $point):?><tr><td><?=h((string)($point['time']??'—'))?></td><td><?=h((string)($point['load1']??'—'))?></td><td class="<?=($point['api_ok']??false)?'ok':'bad'?>"><?=($point['api_ok']??false)?'OK':'FALHA'?></td><td><?=h((string)($point['udp_in_errors']??'—'))?></td><td><?=h((string)($point['rx_drops']??'—'))?></td><td class="<?=($point['xlxd_active']??false)?'ok':'bad'?>"><?=($point['xlxd_active']??false)?'ATIVO':'INATIVO'?></td></tr><?php endforeach;?></tbody></table></div></details>
<details class="soak-details"><summary>Variação de reinícios por serviço</summary><pre><?=h(json_encode($sm['service_restart_deltas']??[],JSON_PRETTY_PRINT|JSON_UNESCAPED_UNICODE)?:'{}')?></pre></details>
<details class="soak-details"><summary>Eventos por serviço</summary><pre><?=h(json_encode($soakData['event_units']??[],JSON_PRETTY_PRINT|JSON_UNESCAPED_UNICODE)?:'{}')?></pre></details>
<p class="soak-note">A coleta é passiva. Contadores acumulados e variações por intervalo são exibidos separadamente. Uma desconexão ou keepalive isolado não é classificado automaticamente como defeito do protocolo.</p>
<?php endif;?>
</section>
<?php endif;?>
<?php if($view==='access'):?>
<section class="p" id="access"><div class="section-head"><div><h2>Controle de Acesso e Interlink</h2><p class="sub">Listas de acesso e ligações entre refletores XLX. Não oferece acesso ao terminal Linux.</p></div><span class="badge">Backup automático · confirmação por senha</span></div><?php if(!$accessOk):?><div class="msg bad">Não foi possível ler as configurações.</div><?php else:?><div class="maintenance"><div class="mini"><h3>Lista branca</h3><p class="muted">Regras ativas: <strong><?=h(implode(', ',(array)($access['whitelist']??[]))?:'nenhuma')?></strong></p><?php if(in_array('*',(array)($access['whitelist']??[]),true)):?><p class="warn">Acesso aberto: a regra * autoriza todos.</p><?php endif;?><form method="post"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="access-add-white"><input name="access_rule" maxlength="9" placeholder="PU2PNY ou PU2*" required><input class="password" type="password" name="access_password" placeholder="Confirme sua senha" required><label class="confirm"><input type="checkbox" name="confirm_access" value="yes" required> Confirmo a alteração.</label><button class="good">Adicionar regra</button></form><details class="new"><summary>Remover regra</summary><form method="post"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="access-delete-white"><input name="access_rule" maxlength="9" required placeholder="Regra exata"><input class="password" type="password" name="access_password" placeholder="Confirme sua senha" required><label class="confirm"><input type="checkbox" name="confirm_access" value="yes" required> Confirmo a remoção.</label><button class="danger">Remover</button></form></details></div><div class="mini"><h3>Lista negra</h3><p class="muted">Bloqueios ativos: <strong><?=h(implode(', ',(array)($access['blacklist']??[]))?:'nenhum')?></strong></p><form method="post"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="access-add-black"><input name="access_rule" maxlength="9" placeholder="PU5BIF ou PU5*" required><input class="password" type="password" name="access_password" placeholder="Confirme sua senha" required><label class="confirm"><input type="checkbox" name="confirm_access" value="yes" required> Confirmo o bloqueio.</label><button class="danger">Bloquear</button></form><details class="new"><summary>Remover bloqueio</summary><form method="post"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="access-delete-black"><input name="access_rule" maxlength="9" required placeholder="Regra exata"><input class="password" type="password" name="access_password" placeholder="Confirme sua senha" required><label class="confirm"><input type="checkbox" name="confirm_access" value="yes" required> Confirmo a remoção.</label><button class="danger">Remover</button></form></details></div><div class="mini"><h3>Interlink XLX</h3><p class="muted">Liga este refletor a outro XLX por módulos compartilhados.</p><p class="warn">O refletor remoto também precisa cadastrar o XLX026 e ambos precisam ser reiniciados de forma controlada para ativar.</p><p class="muted">Ativos: <strong><?php foreach((array)($access['interlinks']??[]) as $i){echo h(($i['callsign']??''). ' · '.($i['address']??'').' · '.($i['modules']??'')).'<br>';}?></strong></p><form method="post"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="access-interlink-add"><label>Refletor XLX remoto<input name="interlink_callsign" maxlength="8" placeholder="XLX123" required></label><label>IP ou domínio do refletor<input name="interlink_address" maxlength="253" placeholder="82.152.174.236 ou exemplo.org" required></label><label>Módulos compartilhados<input name="interlink_modules" maxlength="26" placeholder="C ou BCD" required></label><input class="password" type="password" name="access_password" placeholder="Confirme sua senha" required><label class="confirm"><input type="checkbox" name="confirm_access" value="yes" required> Confirmo a criação/atualização.</label><button class="good">Salvar interlink</button></form><details class="new"><summary>Remover interlink</summary><form method="post"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="access-interlink-delete"><input name="interlink_callsign" maxlength="8" placeholder="XLX123" required><input class="password" type="password" name="access_password" placeholder="Confirme sua senha" required><label class="confirm"><input type="checkbox" name="confirm_access" value="yes" required> Confirmo a remoção.</label><button class="danger">Remover interlink</button></form></details></div></div><?php endif;?></section>
<?php endif;?>
<?php if($view==='radioid'):?>
<section class="p" id="radioid"><div class="section-head"><div><h2>Indicativos &amp; RadioID</h2><p class="sub">Gerencie visualmente a base local usada pelo refletor. Cada alteração cria backup e só publica um novo banco SQL depois de validá-lo.</p></div><span class="badge">Gerenciador protegido · sincronização atômica</span></div>
<?php if($radioStatusOk):?><div class="radio-cards"><div class="radio-card"><span class="muted">Registros RadioID</span><strong><?=number_format((int)($radioStatus['records']??0),0,',','.')?></strong></div><div class="radio-card"><span class="muted">Base CSV</span><strong><?=h(bytesv((int)($radioStatus['csv']['size']??0)))?></strong><small class="muted"><?=h((string)($radioStatus['csv']['mtime_text']??'—'))?></small></div><div class="radio-card"><span class="muted">Banco SQL</span><strong><?=h(bytesv((int)($radioStatus['db']['size']??0)))?></strong><small class="muted"><?=h((string)($radioStatus['db']['mtime_text']??'—'))?></small></div><div class="radio-card"><span class="muted">Integridade</span><strong class="<?=($radioStatus['integrity']??'')==='ok'?'ok':'bad'?>"><?=($radioStatus['integrity']??'')==='ok'?'OK':'Verificar'?></strong></div></div><?php else:?><div class="msg bad">Não foi possível ler o estado da base RadioID.</div><?php endif;?>
<h3>Pesquisar cadastro</h3><form method="post" class="search-form"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="radioid_search"><select name="radio_field" aria-label="Campo de pesquisa"><option value="callsign" <?=$radioSearchField==='callsign'?'selected':''?>>Indicativo</option><option value="dmrid" <?=$radioSearchField==='dmrid'?'selected':''?>>DMR / Radio ID</option><option value="name" <?=$radioSearchField==='name'?'selected':''?>>Nome</option><option value="city" <?=$radioSearchField==='city'?'selected':''?>>Cidade</option><option value="country" <?=$radioSearchField==='country'?'selected':''?>>País</option></select><input name="radio_term" value="<?=h($radioSearchTerm)?>" placeholder="Digite indicativo, Radio ID, nome..." maxlength="80" required><button>Pesquisar</button></form>
<?php if($radioRows):?><div class="table-wrap"><table><thead><tr><th>Radio ID</th><th>Indicativo</th><th>Nome</th><th>Cidade</th><th class="hide-mobile">Estado</th><th class="hide-mobile">País</th><th>Ação</th></tr></thead><tbody><?php foreach($radioRows as $r):$full=trim((string)($r['first_name']??'').' '.(string)($r['last_name']??''));?><tr><td><?=h((string)($r['dmrid']??''))?></td><td><strong><?=h((string)($r['callsign']??''))?></strong></td><td><?=h($full)?></td><td><?=h((string)($r['city']??''))?></td><td class="hide-mobile"><?=h((string)($r['state']??''))?></td><td class="hide-mobile"><?=h((string)($r['country']??''))?></td><td><details class="editbox"><summary>Editar</summary><form method="post"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="radioid_save"><input type="hidden" name="orig_dmrid" value="<?=h((string)($r['dmrid']??''))?>"><input type="hidden" name="orig_callsign" value="<?=h((string)($r['callsign']??''))?>"><div class="form-grid"><label>Radio ID<input name="dmrid" value="<?=h((string)($r['dmrid']??''))?>" inputmode="numeric" maxlength="7"></label><label>Indicativo<input name="callsign" value="<?=h((string)($r['callsign']??''))?>" maxlength="8" required></label><label>Nome<input name="first_name" value="<?=h((string)($r['first_name']??''))?>" maxlength="80" required></label><label>Sobrenome<input name="last_name" value="<?=h((string)($r['last_name']??''))?>" maxlength="80"></label><label>Cidade<input name="city" value="<?=h((string)($r['city']??''))?>" maxlength="80" required></label><label>Estado<input name="state" value="<?=h((string)($r['state']??''))?>" maxlength="80" required></label><label class="wide">País<input name="country" value="<?=h((string)($r['country']??''))?>" maxlength="80" required></label></div><div class="actions" style="margin-top:10px"><button class="good">Salvar e sincronizar</button></div></form><form method="post" style="margin-top:12px"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="radioid_delete"><input type="hidden" name="orig_dmrid" value="<?=h((string)($r['dmrid']??''))?>"><input type="hidden" name="orig_callsign" value="<?=h((string)($r['callsign']??''))?>"><input class="password" type="password" name="radio_password" placeholder="Confirme sua senha" required><label class="confirm"><input type="checkbox" name="confirm_radio_delete" value="yes" required> Confirmo a exclusão deste cadastro.</label><button class="danger">Excluir cadastro</button></form></details></td></tr><?php endforeach;?></tbody></table></div><?php endif;?>
<div class="mini" style="margin:16px 0"><h3>Consultar RadioID.net</h3><p class="muted">Consulta oficial sob demanda para comparar dados externos com a base local. Não altera nem substitui automaticamente o users.db.</p><form method="post" class="search-form"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="radioid_api_search"><input name="radio_api_term" value="<?=h($radioApiTerm)?>" placeholder="Indicativo, ex.: PU2PNY" maxlength="8" required><button class="secondary">Consultar API oficial</button></form><?php if($radioApiRows):?><div class="table-wrap"><table><thead><tr><th>Radio ID</th><th>Indicativo</th><th>Nome</th><th>Cidade</th><th>Estado</th><th>País</th><th>Validação</th><th>Última atividade</th><th>Ação</th></tr></thead><tbody><?php foreach($radioApiRows as $rr):?><tr><td><?=h((string)($rr['radio_id']??$rr['id']??''))?></td><td><strong><?=h((string)($rr['callsign']??''))?></strong></td><td><?=h(trim((string)($rr['fname']??$rr['name']??'').' '.(string)($rr['surname']??'')))?></td><td><?=h((string)($rr['city']??''))?></td><td><?=h((string)($rr['state']??''))?></td><td><?=h((string)($rr['country']??''))?></td><td class="<?=($rr['account_validation_status']??'')==='validated'?'ok':'warn'?>"><?=h((string)($rr['account_validation_status']??'—'))?></td><td><?=h((string)($rr['lastheard']??'—'))?></td><td><form method="post"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="radioid_api_import"><input type="hidden" name="radio_import_id" value="<?=h((string)($rr['radio_id']??$rr['id']??''))?>"><button class="good">Adicionar à base</button></form></td></tr><?php endforeach;?></tbody></table></div><?php elseif($radioApiTerm!==''&&!$bad):?><p class="muted">Nenhum registro encontrado na API oficial.</p><?php endif;?></div>
<details class="new"><summary>+ Adicionar novo cadastro</summary><form method="post"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="radioid_save"><input type="hidden" name="orig_dmrid" value=""><input type="hidden" name="orig_callsign" value=""><div class="form-grid"><label>Radio ID / DMRID<input name="dmrid" inputmode="numeric" maxlength="7" placeholder="7 dígitos"></label><label>Indicativo<input name="callsign" maxlength="8" required></label><label>Nome<input name="first_name" maxlength="80" required></label><label>Sobrenome<input name="last_name" maxlength="80"></label><label>Cidade<input name="city" maxlength="80" required></label><label>Estado<input name="state" maxlength="80" required></label><label class="wide">País<input name="country" maxlength="80" required></label></div><button class="good" style="margin-top:12px">Adicionar e sincronizar</button></form></details>
<div class="maintenance"><div class="mini"><h3>Atualizar banco de indicativos</h3><p>Cria um novo <strong>users.db</strong> separado, valida a integridade e só então publica o arquivo pronto. Se falhar, mantém a base anterior.</p><form method="post"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="radioid_refresh"><input class="password" type="password" name="radio_password" placeholder="Confirme sua senha" required><label class="confirm"><input type="checkbox" name="confirm_radio_refresh" value="yes" required> Confirmo a atualização da base de indicativos.</label><button>Atualizar banco de indicativos</button></form></div><div class="mini"><h3>Verificar integridade</h3><p>Executa uma verificação segura do banco SQL sem alterar os cadastros.</p><form method="post"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="radioid_check"><button class="secondary">Verificar agora</button></form></div></div>
</section>
<?php endif;?>
<?php if($view==='home'):?>
<section class="p"><h2>Listeners UDP</h2><pre><?=h($listeners)?></pre></section><section class="p"><h2>Logs recentes</h2><pre><?=h($logs)?></pre></section><section class="p"><h2>Backups recentes</h2><pre><?=h($backups)?></pre></section><section class="p"><h2>Reiniciar XLXD</h2><p class="muted">Reinicia somente xlxd.service e valida versão, SHA e processo depois.</p><form method="post" class="restart"><input type="hidden" name="csrf" value="<?=h($token)?>"><input type="hidden" name="action" value="restart"><input type="password" name="restart_password" placeholder="Confirme sua senha" required> <button class="danger">Reiniciar XLXD</button><p><label><input type="checkbox" name="confirm_restart" value="yes" required> Confirmo o reinício somente do XLXD.</label></p></form><?php if($restart):?><pre><?=h($restart)?></pre><?php endif;?></section>
<?php endif;?>
<div class="foot">XLX Modern · Controle v<?=h(CTRL_VER)?> · não indexado</div></div></body></html>

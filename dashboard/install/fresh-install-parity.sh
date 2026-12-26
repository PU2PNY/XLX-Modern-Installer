#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'
umask 027

DASH="${XLX_DASHBOARD_DIR:-${INSTALL_DIR:-/var/www/html/xlxd}}"
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
VERSION="$(cat "$ROOT/VERSION" 2>/dev/null || printf 'dev')"
EXPECT_WEB_STACK="${XLX_EXPECT_WEB_STACK:-}"

UI_LANG="${XLX_UI_LANG:-pt-BR}"
ui(){ if [[ "$UI_LANG" == en ]]; then printf '%s' "$2"; else printf '%s' "$1"; fi; }
fail(){ printf '%s %s\n' "$(ui '[ERRO]' '[ERROR]')" "$*" >&2; exit 1; }
ok(){ printf '[OK] %s\n' "$*"; }

[[ "$(id -u)" -eq 0 ]] || fail "$(ui 'Execute como root.' 'Run as root.')"
[[ -f "$DASH/index.php" ]] || fail "$(ui "Index do painel ausente: $DASH/index.php" "Dashboard index missing: $DASH/index.php")"
[[ -f "$DASH/assets/app.js" ]] || fail "$(ui "app.js do painel ausente: $DASH/assets/app.js" "Dashboard app.js missing: $DASH/assets/app.js")"
[[ -f "$DASH/assets/app.css" ]] || fail "$(ui "app.css do painel ausente: $DASH/assets/app.css" "Dashboard app.css missing: $DASH/assets/app.css")"
[[ -f "$DASH/assets/ham-weather-widget.js" ]] || fail "$(ui 'Widget de clima ausente.' 'Weather widget missing.')"
[[ -f "$DASH/config/site.php" ]] || fail "$(ui 'Configuração do site do painel ausente.' 'Dashboard site config missing.')"

if [[ "$EXPECT_WEB_STACK" == nginx ]]; then
    systemctl is-active --quiet nginx || fail "$(ui 'Pilha web final inválida: o Nginx não está ativo.' 'Final web stack invalid: Nginx is not active.')"
    systemctl is-active --quiet php8.2-fpm || fail "$(ui 'Pilha web final inválida: o PHP-FPM não está ativo.' 'Final web stack invalid: PHP-FPM is not active.')"
    if systemctl is-active --quiet apache2; then
        fail "$(ui 'Pilha web final inválida: o Apache ainda está ativo.' 'Final web stack invalid: Apache is still active.')"
    fi
    ok "$(ui 'Pilha web final: Nginx + PHP-FPM; Apache inativo.' 'Final web stack is Nginx + PHP-FPM; Apache is inactive.')"
fi

# A reinstall of the same domain must never reuse JS/CSS cached from an older
# installation. Rewrite every local CSS/JS asset reference with a build token
# unique to this deployed copy, after i18n/template rendering has completed.
ASSET_TOKEN="${VERSION}-$(date -u +%Y%m%d%H%M%S)-$(stat -c %Y "$DASH/assets/app.js")"
python3 - "$DASH/index.php" "$ASSET_TOKEN" <<'PY'
import os,re,sys,tempfile
path=sys.argv[1]
token=sys.argv[2]
text=open(path,encoding='utf-8').read()
pattern=re.compile(r'(assets/[A-Za-z0-9._/-]+\.(?:css|js))(?:\?v=[^\"\'<>\s]*)?')
text,n=pattern.subn(lambda m: m.group(1)+'?v='+token,text)
fd,tmp=tempfile.mkstemp(prefix='.index.',suffix='.tmp',dir=os.path.dirname(path),text=True)
try:
    with os.fdopen(fd,'w',encoding='utf-8') as f:
        f.write(text)
        f.flush(); os.fsync(f.fileno())
    os.chmod(tmp,0o644)
    os.replace(tmp,path)
finally:
    if os.path.exists(tmp): os.unlink(tmp)
print(f'ASSET_REFERENCES_VERSIONED={n}')
PY

# Current public navigation: sound/beep functionality remains available through
# the panel/accessibility logic, but the obsolete standalone "Bip" menu proxy
# must never be visible. This static rule replaces the old MutationObserver
# approach and has no polling/runtime cost.
if ! grep -Fq 'XLX_CURRENT_MENU_PARITY_NO_BIP' "$DASH/assets/app.css"; then
cat >> "$DASH/assets/app.css" <<'CSS'

/* XLX_CURRENT_MENU_PARITY_NO_BIP */
.universal-nav .xlxmodern-menu-sound-control,
.universal-nav [data-xlx-sound-proxy="1"] {
  display: none !important;
  visibility: hidden !important;
  pointer-events: none !important;
}
CSS
fi

# Reject the exact broken weather fallback observed on fresh v1.2.11 installs:
# a single-quoted string containing ${tr(...)} prints source code to visitors.
if grep -Fq 'root.innerHTML='"'"'<div class="hamwx-skeleton">${tr(' "$DASH/assets/ham-weather-widget.js"; then
    fail "$(ui 'Interpolação quebrada no fallback de clima detectada após o build do painel.' 'Broken weather fallback interpolation detected after dashboard build.')"
fi

# Reject stale DOM code that recreates the obsolete Bip proxy in public nav.
if grep -Eq '(createElement|insertAdjacentHTML|innerHTML).*(xlxmodern-menu-sound-control|>Bip<)' "$DASH/assets/history-sound-menu-v1.js" 2>/dev/null; then
    fail "$(ui 'Injeção do menu Bip antigo detectada.' 'Legacy Bip menu injection detected.')"
fi

# Health source is immutable installer input. Historical PUBLIC_URL export artifacts
# must be fixed in Git, never rewritten inside a user's clone during installation.
HEALTH_SOURCE="$ROOT/observability/health/health_monitor.py"
[[ -f "$HEALTH_SOURCE" ]] || fail "$(ui 'Código-fonte do Health ausente.' 'Health source missing.')"
XLX_UI_LANG="$UI_LANG" python3 - "$HEALTH_SOURCE" <<'PYHEALTH'
import ast,os,sys
path=sys.argv[1]
text=open(path,encoding='utf-8').read()
if "\"'+PUBLIC_URL+'" in text:
    raise SystemExit('historical literal PUBLIC_URL artifact present in Health source' if os.environ.get('XLX_UI_LANG') == 'en' else 'artefato literal PUBLIC_URL antigo presente no código do Health')
ast.parse(text,filename=path)
PYHEALTH
ok "$(ui 'Código do Health é imutável e as expressões de URL são válidas.' 'Health source is immutable and URL expressions are valid.')"

# Syntax-check every deployed PHP file. JS syntax is checked in CI with Node;
# Debian 12 runtime does not need Node only for dashboard installation.
while IFS= read -r -d '' phpfile; do
    php -l "$phpfile" >/dev/null || fail "$(ui "Erro de sintaxe PHP: $phpfile" "PHP syntax failure: $phpfile")"
done < <(find "$DASH" -type f -name '*.php' -print0)

DOMAIN="$(php -r '$s=require $argv[1];echo strtolower((string)($s["reflector"]["domain"]??""));' "$DASH/config/site.php")"
[[ "$DOMAIN" =~ ^[a-z0-9.-]+$ ]] || fail "$(ui 'Domínio inválido na configuração do painel.' 'Invalid dashboard domain in site config.')"

SCHEME=http
PORT=80
if [[ -s "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" && -s "/etc/letsencrypt/live/$DOMAIN/privkey.pem" ]]; then
    SCHEME=https
    PORT=443
fi
BASE="$SCHEME://$DOMAIN"
CURL=(curl --noproxy '*' -kfsS --max-time 20 --resolve "$DOMAIN:$PORT:127.0.0.1")

# The dashboard is not considered ready merely because files exist. First prove
# that the PHP worker identity can read every runtime source, then exercise the
# same live APIs used by the browser. This makes clean-install failures explicit.
for source_key in xml_path log_path users_db; do
    source_path="$(php -r '$c=require $argv[1]; echo (string)($c[$argv[2]]??"");' "$DASH/config.php" "$source_key")"
    [[ -n "$source_path" ]] || fail "$(ui "Caminho de fonte ausente na configuração: $source_key" "Runtime source path missing from config: $source_key")"
    if ! runuser -u www-data -- test -r "$source_path"; then
        fail "$(ui "Fonte sem permissão de leitura para www-data: $source_key=$source_path" "Runtime source is not readable by www-data: $source_key=$source_path")"
    fi
done
ok "$(ui 'Fontes XML/log/banco em execução podem ser lidas pelo www-data.' 'Runtime XML/log/database sources are readable by www-data.')"

# Remove only generated response caches so this installation gate validates the
# current filesystem and services, not a response created during an earlier
# intermediate Apache request. Lock files are intentionally left untouched.
rm -f /var/cache/xlx-dashboard/status*.json 2>/dev/null || true
if [[ -d /var/cache/nginx/xlx-modern/fpm ]]; then
    find /var/cache/nginx/xlx-modern/fpm -type f -delete 2>/dev/null || true
fi

status_json="$("${CURL[@]}" "$BASE/api/status.php?history_hours=24&fresh_install_probe=1")" || fail "$(ui 'Teste HTTP do status.php falhou.' 'status.php HTTP probe failed.')"
if ! printf '%s' "$status_json" | php -r '
$d=json_decode(stream_get_contents(STDIN),true);
if(!is_array($d)||empty($d["ok"])) exit(1);
if(!isset($d["modules"])||!is_array($d["modules"])||count($d["modules"])<1) exit(2);
$s=$d["sources"]??[];
foreach(["xml","log","db"] as $k){if(empty($s[$k])) exit(3);}
'; then
    printf '%s' "$status_json" | XLX_UI_LANG="$UI_LANG" php -r '
$en=getenv("XLX_UI_LANG")==="en"; $tag=$en?"[ERROR]":"[ERRO]";
$d=json_decode(stream_get_contents(STDIN),true);
if(!is_array($d)){fwrite(STDERR,$tag.($en?" status.php returned invalid JSON\n":" status.php retornou JSON inválido\n")); exit;}
$src=$d["sources"]??[];
fwrite(STDERR,$tag.sprintf($en?" status.php diagnostic: ok=%s error=%s modules=%d sources(xml=%s log=%s db=%s)\n":" diagnóstico do status.php: ok=%s erro=%s módulos=%d fontes(xml=%s log=%s db=%s)\n",
    !empty($d["ok"])?"true":"false",
    (string)($d["error"]??"none"),
    is_array($d["modules"]??null)?count($d["modules"]):0,
    !empty($src["xml"])?"true":"false",
    !empty($src["log"])?"true":"false",
    !empty($src["db"])?"true":"false"));
' >&2 || true
    fail "$(ui 'Validação do JSON/fontes do status.php falhou.' 'status.php JSON/source validation failed.')"
fi
ok "$(ui 'Caminho de dados ao vivo do status.php validado.' 'status.php live data path validated.')"

live_json="$("${CURL[@]}" "$BASE/api/live.php?fresh_install_probe=1")" || fail "$(ui 'Teste HTTP do live.php falhou.' 'live.php HTTP probe failed.')"
printf '%s' "$live_json" | php -r '
$d=json_decode(stream_get_contents(STDIN),true);
if(!is_array($d)||empty($d["ok"])) exit(1);
' || fail "$(ui 'Validação do JSON do live.php falhou.' 'live.php JSON validation failed.')"
ok "$(ui 'Caminho de dados do live.php validado.' 'live.php data path validated.')"

# Canonical public URLs must render through the final web edge. Empty current
# traffic is valid; a broken route, redirect mismatch or server error is not.
for public_path in /ao-vivo /conectados /modulos /ranking /refletores /certificado /aprs-dprs; do
    "${CURL[@]}" "$BASE$public_path?fresh_install_probe=1" >/dev/null || fail "$(ui "Rota do painel falhou: $public_path" "Dashboard route failed: $public_path")"
done
ok "$(ui 'Rotas canônicas do painel validadas.' 'Canonical dashboard routes validated.')"

# The private Admin route is also installation readiness. Validate the exact
# saved slug through the same final Nginx/PHP-FPM edge, even while HTTPS waits.
ADMIN_ROUTE_FILE='/etc/xlx-modern-control/route'
[[ -s "$ADMIN_ROUTE_FILE" ]] || fail "$(ui 'Arquivo da rota privada do Admin ausente.' 'Private Admin route file is missing.')"
ADMIN_SLUG="$(tr -d '\r\n' < "$ADMIN_ROUTE_FILE")"
[[ "$ADMIN_SLUG" =~ ^[a-z0-9][a-z0-9-]{1,31}$ ]] || fail "$(ui 'Slug da rota privada do Admin inválido.' 'Private Admin route slug is invalid.')"
ADMIN_HTML="$(mktemp /tmp/xlx-admin-readiness.XXXXXX.html)"
cleanup_admin_probe(){ rm -f "$ADMIN_HTML"; }
trap cleanup_admin_probe EXIT
"${CURL[@]}" "$BASE/$ADMIN_SLUG/" -o "$ADMIN_HTML" || fail "$(ui 'Teste HTTP da rota privada do Admin falhou.' 'Private Admin route HTTP probe failed.')"
[[ -s "$ADMIN_HTML" ]] || fail "$(ui 'A rota privada do Admin retornou resposta vazia.' 'Private Admin route returned an empty response.')"
grep -Eq 'Restricted access|Acesso restrito' "$ADMIN_HTML" || fail "$(ui 'A rota privada do Admin não exibiu a tela de autenticação.' 'Private Admin route did not render the authentication screen.')"
cleanup_admin_probe
trap - EXIT
ok "$(ui 'Rota privada do Admin validada pela borda web final.' 'Private Admin route validated through the final web edge.')"

printf 'ASSET_BUILD_TOKEN=%s\n' "$ASSET_TOKEN"
printf 'PANEL_RUNTIME_PARITY=OK\n'

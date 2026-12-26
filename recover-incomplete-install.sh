#!/usr/bin/env bash
set -Eeuo pipefail
export PYTHONDONTWRITEBYTECODE=1
IFS=$'\n\t'
umask 077

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
STATE="${XLX_INSTALL_STATE_FILE:-/opt/xlx-modern-installer/runtime/install-input.env}"
DASH="${XLX_DASHBOARD_DIR:-/var/www/html/xlxd}"
BACKUP_ROOT="/var/backups/xlx-reflector/recovery"
LOG_ROOT="/var/log/xlx-reflector/recovery"

ui_lang(){
  local l="${XLX_UI_LANG:-}" site="${XLX_DASHBOARD_DIR:-/var/www/html/xlxd}/config/site.php"
  if [[ -z "$l" && -r "$site" ]] && command -v php >/dev/null 2>&1; then
    l="$(php -r '$c=require $argv[1];echo (string)($c["locale"]["default"]??"");' "$site" 2>/dev/null || true)"
  fi
  if [[ -z "$l" && "${LANG:-}" == pt* ]]; then l=pt-BR; fi
  if [[ "$l" == pt* ]]; then printf 'pt-BR'; else printf 'en'; fi
}
UI_LANG="$(ui_lang)"
say(){ [[ "$UI_LANG" == en ]] && printf '%s' "$2" || printf '%s' "$1"; }
ok(){ printf '\033[0;32m[OK]\033[0m %s\n' "$*"; }
warn(){ printf '\033[1;33m%s\033[0m %s\n' "$(say '[ATENÇÃO]' '[WARNING]')" "$*"; }
fail(){ printf '\033[0;31m%s\033[0m %s\n' "$(say '[ERRO]' '[ERROR]')" "$*" >&2; exit 1; }

[[ "$(id -u)" -eq 0 ]] || fail "$(say 'Execute como root.' 'Run as root.')"
[[ -x /xlxd/xlxd ]] || fail "$(say 'XLXD existente não encontrado em /xlxd/xlxd; este recuperador é somente para instalação parcialmente concluída.' 'No existing XLXD at /xlxd/xlxd; this recovery tool is only for a partially completed installation.')"
[[ -r "$STATE" ]] || fail "$(say "Estado da instalação não encontrado: $STATE" "Installation state not found: $STATE")"
[[ "$(stat -c '%U' "$STATE")" == root ]] || fail "$(say 'O arquivo de estado não pertence ao root; recuperação cancelada por segurança.' 'The state file is not owned by root; recovery cancelled for safety.')"

# O arquivo é gerado pelo próprio instalador com printf %q e contém a senha
# administrativa. Ele é carregado sem nunca imprimir seu conteúdo.
# shellcheck disable=SC1090
source "$STATE"
: "${DOMAIN:?$(say 'DOMAIN ausente no estado da instalação' 'DOMAIN missing from installation state')}"
: "${XLX_CONTROL_USERNAME:?$(say 'Usuário Admin ausente no estado da instalação' 'Admin username missing from installation state')}"
: "${XLX_CONTROL_PASSWORD:?$(say 'Senha Admin ausente no estado da instalação' 'Admin password missing from installation state')}"
: "${XLX_ADMIN_SLUG:?$(say 'Slug Admin ausente no estado da instalação' 'Admin slug missing from installation state')}"

DASH_LANG='pt-BR'
if [[ -f "$DASH/config/site.php" ]] && command -v php >/dev/null 2>&1; then
  detected="$(php -r '$c=require $argv[1];echo (string)($c["locale"]["default"]??"");' "$DASH/config/site.php" 2>/dev/null || true)"
  case "$detected" in pt-BR|en|es|fr|de|it) DASH_LANG="$detected" ;; esac
fi
STAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP="$BACKUP_ROOT/$STAMP"
LOG="$LOG_ROOT/recovery_$STAMP.log"
mkdir -p "$BACKUP" "$LOG_ROOT"
chmod 700 "$BACKUP" "$LOG_ROOT"
exec > >(tee -a "$LOG") 2>&1

repo_diff_hash(){
  git -C "$ROOT" diff --no-ext-diff --binary HEAD 2>/dev/null | sha256sum | awk '{print $1}'
}
REPO_DIFF_HASH_BEFORE="$(repo_diff_hash)"
REPO_TRACKED_STATUS_BEFORE="$(git -C "$ROOT" status --porcelain --untracked-files=no 2>/dev/null || true)"

echo "$(say '=== XLX MODERN — RECUPERAÇÃO DE INSTALAÇÃO INCOMPLETA ===' '=== XLX MODERN — INCOMPLETE INSTALLATION RECOVERY ===')"
echo "Commit: $(git -C "$ROOT" rev-parse HEAD 2>/dev/null || echo unknown)"
echo "Dashboard: $DASH"
echo "$(say 'Idioma' 'Language'): $DASH_LANG"
echo "$(say 'Credenciais administrativas: preservadas e não exibidas.' 'Admin credentials: preserved and not displayed.')"

if [[ -d "$DASH" ]]; then
  tar -C "$(dirname "$DASH")" -czf "$BACKUP/dashboard.before.tar.gz" "$(basename "$DASH")"
  sha256sum "$BACKUP/dashboard.before.tar.gz" > "$BACKUP/dashboard.before.tar.gz.sha256"
  sha256sum -c "$BACKUP/dashboard.before.tar.gz.sha256" >/dev/null
  ok "$(say "Backup do dashboard verificado: $BACKUP/dashboard.before.tar.gz" "Dashboard backup verified: $BACKUP/dashboard.before.tar.gz")"
fi

export XLX_CONTROL_USERNAME XLX_CONTROL_PASSWORD XLX_ADMIN_SLUG

ok "$(say 'Retomando a instalação a partir do dashboard; o núcleo XLXD será preservado.' 'Resuming installation from the dashboard step; the XLXD core will be preserved.')"
XLX_INSTALL_STATE_FILE="$STATE" XLX_UI_LANG="$UI_LANG" \
XLX_CONTROL_USERNAME="$XLX_CONTROL_USERNAME" XLX_CONTROL_PASSWORD="$XLX_CONTROL_PASSWORD" XLX_ADMIN_SLUG="$XLX_ADMIN_SLUG" \
  bash "$ROOT/modules/60-dashboard-modern.sh" "--lang=$DASH_LANG"

ok "$(say 'Configurando Nginx + PHP-FPM.' 'Configuring Nginx + PHP-FPM.')"
XLX_DASHBOARD_DIR="$DASH" XLX_UI_LANG="$UI_LANG" \
  bash "$ROOT/modules/70-nginx.sh" "--dashboard-dir=$DASH"

ok "$(say 'Provisionando APRS/D-PRS e observabilidade.' 'Provisioning APRS/D-PRS and observability.')"
XLX_DASHBOARD_DIR="$DASH" XLX_UI_LANG="$UI_LANG" \
  bash "$ROOT/modules/67-aprs-dprs.sh" "--dashboard-dir=$DASH"
XLX_DASHBOARD_DIR="$DASH" XLX_UI_LANG="$UI_LANG" \
  bash "$ROOT/modules/71-observability.sh" "--dashboard-dir=$DASH"

ok "$(say 'Executando paridade final.' 'Running final parity check.')"
XLX_EXPECT_WEB_STACK=nginx XLX_DASHBOARD_DIR="$DASH" XLX_UI_LANG="$UI_LANG" \
  bash "$ROOT/dashboard/install/fresh-install-parity.sh"

for svc in xlxd.service nginx.service php8.2-fpm.service; do
  systemctl is-active --quiet "$svc" || fail "$(say "Serviço obrigatório inativo: $svc" "Required service inactive: $svc")"
  ok "$(say "Serviço ativo: $svc" "Service active: $svc")"
done
if systemctl list-unit-files xlxecho.service --no-legend 2>/dev/null | grep -q .; then
  systemctl is-active --quiet xlxecho.service || fail "$(say 'XLX Echo instalado, porém inativo.' 'XLX Echo is installed but inactive.')"
  ok "$(say 'Serviço ativo: xlxecho.service' 'Service active: xlxecho.service')"
fi
if systemctl is-active --quiet apache2.service; then
  fail "$(say 'Apache permaneceu ativo; Nginx deve ser o único servidor web.' 'Apache is still active; Nginx must be the only web server.')"
fi
ok "$(say 'Apache inativo, conforme arquitetura do painel.' 'Apache is inactive, as the dashboard architecture requires.')"
nginx -t

HTTP_CODE="$(curl --noproxy '*' -sS -o /dev/null -w '%{http_code}' -H "Host: $DOMAIN" http://127.0.0.1/ao-vivo || true)"
[[ "$HTTP_CODE" == 200 ]] || fail "$(say "Painel local via HTTP não respondeu 200 (HTTP=$HTTP_CODE)." "Local dashboard over HTTP did not return 200 (HTTP=$HTTP_CODE).")"
ok "$(say 'Painel local via HTTP respondeu 200.' 'Local dashboard over HTTP returned 200.')"

if [[ -s "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" && -s "/etc/letsencrypt/live/$DOMAIN/privkey.pem" ]]; then
  HTTPS_CODE="$(curl --noproxy '*' -ksS --resolve "$DOMAIN:443:127.0.0.1" -o /dev/null -w '%{http_code}' "https://$DOMAIN/ao-vivo" || true)"
  [[ "$HTTPS_CODE" == 200 ]] || fail "$(say "Certificado existe, mas HTTPS local não respondeu 200 (HTTP=$HTTPS_CODE)." "Certificate exists but local HTTPS did not return 200 (HTTP=$HTTPS_CODE).")"
  ok "$(say 'HTTPS local respondeu 200.' 'Local HTTPS returned 200.')"
else
  warn "$(say 'HTTPS ainda está pendente. Isso não invalida o painel HTTP quando o Let’s Encrypt estiver temporariamente limitado.' 'HTTPS is still pending. This does not invalidate the HTTP dashboard while Let’s Encrypt is temporarily rate limited.')"
  if systemctl is-enabled --quiet xlx-modern-https-retry.timer 2>/dev/null; then
    ok "$(say 'Timer automático de nova tentativa HTTPS está habilitado.' 'Automatic HTTPS retry timer is enabled.')"
  else
    warn "$(say 'Timer automático HTTPS não está habilitado; revise a etapa de certificado.' 'Automatic HTTPS timer is not enabled; review the certificate step.')"
  fi
fi

REPO_DIFF_HASH_AFTER="$(repo_diff_hash)"
REPO_TRACKED_STATUS_AFTER="$(git -C "$ROOT" status --porcelain --untracked-files=no 2>/dev/null || true)"
if [[ "$REPO_DIFF_HASH_AFTER" != "$REPO_DIFF_HASH_BEFORE" || "$REPO_TRACKED_STATUS_AFTER" != "$REPO_TRACKED_STATUS_BEFORE" ]]; then
  printf '%s\n' "$REPO_TRACKED_STATUS_AFTER" >&2
  fail "$(say 'A recuperação alterou arquivos rastreados do próprio instalador; execução interrompida para preservar a árvore Git.' 'Recovery modified tracked installer files; execution stopped to preserve the Git tree.')"
fi
ok "$(say 'A recuperação não alterou o código-fonte rastreado do instalador; alterações locais preexistentes foram preservadas.' 'Recovery did not change tracked installer sources; pre-existing local changes were preserved.')"

printf '\nRECOVERY_STATUS=OK\n'
printf 'ADMIN_ROUTE=/%s/\n' "$XLX_ADMIN_SLUG"
printf 'DASHBOARD_HTTP=http://%s/ao-vivo\n' "$DOMAIN"
if [[ -s "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" ]]; then
  printf 'DASHBOARD_HTTPS=https://%s/ao-vivo\n' "$DOMAIN"
else
  printf 'DASHBOARD_HTTPS=PENDING\n'
fi
printf 'LOG=%s\n' "$LOG"

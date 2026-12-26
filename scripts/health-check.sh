#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

# Read-only XLX health check.
# This script does not restart services, edit configuration or open ports.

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
RED=$'\033[31m'; YELLOW=$'\033[33m'; GREEN=$'\033[32m'; BLUE=$'\033[34m'; RESET=$'\033[0m'
info(){ printf '%s[INFO]%s %s\n' "$BLUE" "$RESET" "$*"; }
ok(){ printf '%s[OK]%s %s\n' "$GREEN" "$RESET" "$*"; }
warn(){ printf '%s%s%s %s\n' "$YELLOW" "$(say '[ATENÇÃO]' '[WARNING]')" "$RESET" "$*"; }
fail(){ printf '%s%s%s %s\n' "$RED" "$(say '[ERRO]' '[ERROR]')" "$RESET" "$*"; }
section(){ printf '\n============================================================\n%s\n============================================================\n' "$*"; }

check_service(){
    local service="$1"
    if ! systemctl list-unit-files "${service}.service" --no-legend 2>/dev/null | grep -q .; then
        warn "$(say "$service.service não encontrado" "$service.service not installed")"
        return 0
    fi
    if systemctl is-active --quiet "$service"; then
        ok "$(say "$service ativo" "$service active")"
    else
        fail "$(say "$service inativo" "$service inactive")"
        systemctl status "${service}.service" --no-pager -l 2>/dev/null | tail -n 12 || true
    fi
}

section "XLX MODERN INSTALLER — HEALTH CHECK"
info "$(say 'Data' 'Date'): $(date --iso-8601=seconds 2>/dev/null || date)"
info "Host: $(hostname -f 2>/dev/null || hostname)"
info "Kernel: $(uname -srmo)"

section "$(say 'SISTEMA' 'SYSTEM')"
if [ -r /etc/os-release ]; then
    . /etc/os-release
    info "OS: ${PRETTY_NAME:-unknown}"
fi
info "$(say 'Arquitetura' 'Architecture'): $(uname -m)"
info "$(say 'Memória' 'Memory'): $(awk '/MemTotal:/ {printf "%.0f MB", $2/1024}' /proc/meminfo)"
info "$(say 'Disco livre' 'Free disk'): $(df -hP / | awk 'NR==2 {print $4}')"

section "$(say 'SERVIÇOS' 'SERVICES')"
check_service xlxd
check_service apache2
check_service xlxecho

section "$(say 'ARQUIVOS PRINCIPAIS' 'MAIN FILES')"
for path in \
    /xlxd/xlxd \
    /xlxd/users_db \
    /xlxd/callinghome.php \
    /xlxd/xlxd.whitelist \
    /xlxd/xlxd.blacklist \
    /xlxd/xlxd.interlink \
    /etc/systemd/system/xlxd.service \
    /var/www/html/xlxd; do
    if [ -e "$path" ]; then ok "$path"; else warn "$(say "ausente: $path" "missing: $path")"; fi
done

section "APACHE"
if command -v apache2ctl >/dev/null 2>&1; then
    apache2ctl configtest || true
else
    warn "$(say 'apache2ctl não encontrado' 'apache2ctl not found')"
fi

section "$(say 'PORTAS EM ESCUTA' 'LISTENING PORTS')"
if command -v ss >/dev/null 2>&1; then
    ss -lntup 2>/dev/null || true
else
    warn "$(say 'ss não encontrado' 'ss not found')"
fi

section "$(say 'PROCESSO XLXD' 'XLXD PROCESS')"
ps aux | grep '[x]lxd' || warn "$(say 'processo xlxd não encontrado' 'xlxd process not found')"

section "$(say 'LOGS RECENTES' 'RECENT LOGS')"
if systemctl list-unit-files xlxd.service --no-legend 2>/dev/null | grep -q .; then
    journalctl -u xlxd.service -n 30 --no-pager 2>/dev/null || true
fi

section "$(say 'RESULTADO' 'RESULT')"
info "$(say 'Diagnóstico somente leitura concluído.' 'Read-only health check completed.')"
info "$(say 'Nenhuma configuração foi alterada.' 'No configuration was changed.')"

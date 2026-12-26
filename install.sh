#!/usr/bin/env bash
set -Eeuo pipefail
export PYTHONDONTWRITEBYTECODE=1
# XLX_ERROR_TRACE_V1 — never return silently to the shell on an unexpected failure.
_xlx_error_trace(){
  local rc=$?
  printf '\n[ERROR] file=%s line=%s rc=%s command=%q\n' \
    "${BASH_SOURCE[1]:-${BASH_SOURCE[0]}}" \
    "${BASH_LINENO[0]:-$LINENO}" "$rc" "$BASH_COMMAND" >&2
  return "$rc"
}
trap _xlx_error_trace ERR
IFS=$'\n\t'
umask 077

readonly ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# XLX Modern Installer
# Mantenedor da versão modificada: Dario — PU2PNY
# Base técnica: Daniel K. — PP5PK / PP5PK/XLX_Installer

readonly REPOSITORY="local:vendor/pp5pk-installer"
readonly REVIEWED_COMMIT="vendor-pinned-PP5PK-20b4893"
readonly EXPECTED_INSTALLER_SHA256="47a05bd93f191b0cfd36e23ed94bfbc0328f01c03fa710e60c5f75ee5b6d725e"
readonly WORK_ROOT="/opt/xlx-modern-installer"
readonly SOURCE_DIR="${WORK_ROOT}/vendor/pp5pk-installer"
readonly BACKUP_ROOT="/var/backups/xlx-reflector"
readonly LOG_ROOT="/var/log/xlx-reflector/installer"
readonly DEFAULT_DASHBOARD_DIR="/var/www/html/xlxd"

MODE="install"
ALLOW_REMNANTS="no"
DASHBOARD_ONLY="no"
DASHBOARD_LANG=""
CERTIFICATES=""
CERT_COUNTRY=""
PROTECTED_CORE="yes"
UI_LANG="pt-BR"
UI_LANG_EXPLICIT="no"
CHECK_READY="yes"

# Resolve the installer/operator language before parsing options that may print
# help or errors. Dashboard content language remains an independent setting.
for arg in "$@"; do
    case "$arg" in
        --ui-lang=*) UI_LANG="${arg#*=}"; UI_LANG_EXPLICIT="yes" ;;
    esac
done
if [ "$UI_LANG_EXPLICIT" != "yes" ]; then
    for arg in "$@"; do
        case "$arg" in
            --lang=en) UI_LANG="en" ;;
            --lang=*) UI_LANG="pt-BR" ;;
        esac
    done
fi

print_help() {
    if [ "$UI_LANG" = "en" ]; then
        cat <<'HELP_EN'
XLX Modern Installer

Usage:
  sudo bash install.sh --check
  sudo bash install.sh
  sudo bash install.sh --lang=en
  sudo bash install.sh --ui-lang=en --lang=es
  sudo bash install.sh --dashboard-only

Options:
  --check
      Checks the server only. Does not install or change XLX.

  --lang=CODE
      Sets the public dashboard language independently from the installer language.
      pt-BR | en | es | fr | de | it

  --standard-core
      Keeps the standard XLXD core instead of the protected one.

  --certificates=yes|no
      Offers participation certificates to visitors, or leaves them disabled.
      You can change this later in the private Admin.

  --cert-country=CODE
      Calendar of special dates for the certificates.
      INTL | BR | PT | US | GB | ES | FR | DE | IT | AR | MX | CA | AU | JP

  --ui-lang=CODE
      Sets the installer/operator language.
      pt-BR | en

  --dashboard-only
      Updates or reinstalls only the modern dashboard on an existing XLXD.
      It preserves the XLXD core, creates a safety backup, and does not run a
      full reflector installation.

  --allow-remnants
      Allows continuing when only old installation remnants exist.
      It never deletes files automatically.

  --force-clean
      Legacy alias for --allow-remnants. It does not clean files automatically.
HELP_EN
    else
        cat <<'HELP_PT'
XLX Modern Installer

Uso:
  sudo bash install.sh --check
  sudo bash install.sh
  sudo bash install.sh --lang=pt-BR
  sudo bash install.sh --ui-lang=pt-BR --lang=es
  sudo bash install.sh --dashboard-only

Opções:
  --check
      Apenas verifica o servidor. Não instala nem altera o XLX.

  --lang=CODE
      Define o idioma do painel público independentemente do idioma do instalador.
      pt-BR | en | es | fr | de | it

  --standard-core
      Mantém o núcleo XLXD padrão em vez do núcleo protegido.

  --certificates=yes|no
      Oferece certificados de participação aos visitantes ou deixa desativado.
      Você pode mudar depois no Admin privado.

  --cert-country=CODE
      Calendário de datas especiais dos certificados.
      INTL | BR | PT | US | GB | ES | FR | DE | IT | AR | MX | CA | AU | JP

  --ui-lang=CODE
      Define o idioma do instalador/operador.
      pt-BR | en

  --dashboard-only
      Atualiza ou reinstala somente o painel moderno em um XLXD existente.
      Preserva o núcleo XLXD, cria backup preventivo e não executa a instalação
      completa do refletor.

  --allow-remnants
      Permite continuar quando existem apenas vestígios de instalação antiga.
      Não apaga arquivos automaticamente.

  --force-clean
      Alias legado de --allow-remnants. Não executa limpeza automática.
HELP_PT
    fi
}

for arg in "$@"; do
    case "$arg" in
        --check|--dry-run) MODE="check" ;;
        --dashboard-only) DASHBOARD_ONLY="yes" ;;
        --allow-remnants|--force-clean) ALLOW_REMNANTS="yes" ;;
        --lang=*) DASHBOARD_LANG="${arg#*=}" ;;
        --ui-lang=*) UI_LANG="${arg#*=}"; UI_LANG_EXPLICIT="yes" ;;
        --standard-core) PROTECTED_CORE="no" ;;
        --certificates=*) CERTIFICATES="${arg#*=}" ;;
        --cert-country=*) CERT_COUNTRY="${arg#*=}"; CERT_COUNTRY="${CERT_COUNTRY^^}" ;;
        --classic) ;; # accepted for compatibility: this is the only mode
        -h|--help) print_help; exit 0 ;;
        *)
            if [ "$UI_LANG" = "en" ]; then
                printf 'ERROR: unknown option: %s\n' "$arg" >&2
            else
                printf 'ERRO: opção desconhecida: %s\n' "$arg" >&2
            fi
            exit 2
            ;;
    esac
done

if [ "$UI_LANG_EXPLICIT" != "yes" ]; then
    case "$DASHBOARD_LANG" in
        en) UI_LANG="en" ;;
        *) UI_LANG="pt-BR" ;;
    esac
fi
case "$UI_LANG" in
    pt-BR|en) ;;
    *) printf '%s: %s\n' "${UI_LANG,,}" "invalid installer language" >&2; exit 2 ;;
esac
export XLX_UI_LANG="$UI_LANG"

RED=$'\033[31m'; YELLOW=$'\033[33m'; GREEN=$'\033[32m'; BLUE=$'\033[34m'; RESET=$'\033[0m'

msg() {
    local pt="$1" en="$2"
    if [ "$UI_LANG" = "en" ]; then printf '%s' "$en"; else printf '%s' "$pt"; fi
}
info()  { printf '%s[INFO]%s %s\n' "$BLUE" "$RESET" "$*"; }
ok()    { printf '%s[OK]%s %s\n' "$GREEN" "$RESET" "$*"; }
warn()  { if [ "$UI_LANG" = "en" ]; then printf '%s[WARNING]%s %s\n' "$YELLOW" "$RESET" "$*"; else printf '%s[ATENÇÃO]%s %s\n' "$YELLOW" "$RESET" "$*"; fi; }
fatal() { if [ "$UI_LANG" = "en" ]; then printf '%s[ERROR]%s %s\n' "$RED" "$RESET" "$*" >&2; else printf '%s[ERRO]%s %s\n' "$RED" "$RESET" "$*" >&2; fi; exit 1; }
section() { printf '\n============================================================\n%s\n============================================================\n' "$*"; }

validate_options() {
    case "$DASHBOARD_LANG" in
        ""|pt-BR|en|es|fr|de|it) ;;
        *) fatal "$(msg "Idioma inválido: $DASHBOARD_LANG. Use pt-BR, en, es, fr, de ou it." "Invalid language: $DASHBOARD_LANG. Use pt-BR, en, es, fr, de, or it.")" ;;
    esac
    case "$CERTIFICATES" in
        ""|yes|no) ;;
        *) fatal "$(msg "Opção inválida: --certificates=$CERTIFICATES. Use yes ou no." "Invalid option: --certificates=$CERTIFICATES. Use yes or no.")" ;;
    esac
    case "$CERT_COUNTRY" in
        ""|INTL|BR|PT|US|GB|ES|FR|DE|IT|AR|MX|CA|AU|JP) ;;
        *) fatal "$(msg "Calendário inválido: $CERT_COUNTRY." "Invalid calendar: $CERT_COUNTRY.")" ;;
    esac
}

require_root() {
    [ "$(id -u)" -eq 0 ] || fatal "$(msg "Execute como root: sudo bash $0" "Run as root: sudo bash $0")"
}

select_ui_language() {
    [ -n "$DASHBOARD_LANG" ] && return 0
    [ -t 0 ] || return 0

    section "XLX MODERN INSTALLER — PU2PNY"
    printf '%s\n' "Selecione o idioma / Select language:"
    printf '%s\n' "  1) Português (Brasil) [padrão]"
    printf '%s\n' "  2) English"
    local choice=""
    while :; do
        printf '%s' "Opção / Option [1]: "
        read -r choice || choice=""
        case "${choice,,}" in
            2|e|en|english) UI_LANG="en"; break ;;
            ""|1|p|pt|pt-br|portugues|português) UI_LANG="pt-BR"; break ;;
            *) warn "Opção inválida. Digite 1 para Português ou 2 para English. / Invalid option. Type 1 for Portuguese or 2 for English." ;;
        esac
    done
    export XLX_UI_LANG="$UI_LANG"
    ok "$(msg "Idioma selecionado: Português (Brasil)." "Selected language: English.")"
}

dashboard_language_name() {
    case "$1" in
        pt-BR) printf '%s' 'Português (Brasil)' ;;
        en) printf '%s' 'English' ;;
        es) printf '%s' 'Español' ;;
        fr) printf '%s' 'Français' ;;
        de) printf '%s' 'Deutsch' ;;
        it) printf '%s' 'Italiano' ;;
        *) printf '%s' "$1" ;;
    esac
}

select_dashboard_language() {
    [ -n "$DASHBOARD_LANG" ] && return 0

    if [ ! -t 0 ]; then
        DASHBOARD_LANG="$UI_LANG"
        return 0
    fi

    local choice="" default_choice="1"
    [ "$UI_LANG" = "en" ] && default_choice="2"
    section "$(msg "IDIOMA DO PAINEL" "DASHBOARD LANGUAGE")"
    printf '%s\n' "  1) Português (Brasil)"
    printf '%s\n' "  2) English"
    printf '%s\n' "  3) Español"
    printf '%s\n' "  4) Français"
    printf '%s\n' "  5) Deutsch"
    printf '%s\n' "  6) Italiano"

    while :; do
        printf '%s' "$(msg "Escolha o idioma exibido no painel [$default_choice]: " "Choose the language displayed on the dashboard [$default_choice]: ")"
        read -r choice || choice=""
        choice="${choice:-$default_choice}"
        case "$choice" in
            1) DASHBOARD_LANG="pt-BR"; break ;;
            2) DASHBOARD_LANG="en"; break ;;
            3) DASHBOARD_LANG="es"; break ;;
            4) DASHBOARD_LANG="fr"; break ;;
            5) DASHBOARD_LANG="de"; break ;;
            6) DASHBOARD_LANG="it"; break ;;
            *) warn "$(msg "Opção inválida. Digite um número de 1 a 6." "Invalid option. Type a number from 1 to 6.")" ;;
        esac
    done
    ok "$(msg "Idioma do painel selecionado: $(dashboard_language_name "$DASHBOARD_LANG")." "Selected dashboard language: $(dashboard_language_name "$DASHBOARD_LANG").")"
}

# Optional certificates. A dashboard-only update never asks and never overwrites
# what the operator chose in the Admin; explicit flags always win.
select_certificates() {
    local choice="" index=1 default_index=1 code suggested
    local codes=(INTL BR PT US GB ES FR DE IT AR MX CA AU JP)
    local names=("$(msg "Internacional" "International")" "Brasil" "Portugal" "United States" "United Kingdom" "España" "France" "Deutschland" "Italia" "Argentina" "México" "Canada" "Australia" "Japan")
    case "$DASHBOARD_LANG" in
        pt-BR) suggested="BR" ;; fr) suggested="FR" ;; de) suggested="DE" ;; it) suggested="IT" ;; *) suggested="INTL" ;;
    esac

    if [ "$DASHBOARD_ONLY" != "yes" ]; then
        if [ -z "$CERTIFICATES" ] && [ -t 0 ] && [ "$MODE" = "install" ]; then
            section "$(msg "CERTIFICADOS DE PARTICIPAÇÃO (OPCIONAL)" "PARTICIPATION CERTIFICATES (OPTIONAL)")"
            printf '%s\n' "$(msg "Quem transmitir no refletor poderá baixar um certificado com QR Code." "Operators who transmit on the reflector can download a certificate with a QR code.")"
            while :; do
                printf '%s' "$(msg "Oferecer certificados? [S/n]: " "Offer certificates? [Y/n]: ")"
                read -r choice || choice=""
                case "${choice,,}" in
                    ""|s|sim|y|yes) CERTIFICATES="yes"; break ;;
                    n|nao|não|no) CERTIFICATES="no"; break ;;
                    *) warn "$(msg "Digite S ou N." "Type Y or N.")" ;;
                esac
            done
            if [ "$CERTIFICATES" = "yes" ] && [ -z "$CERT_COUNTRY" ]; then
                for code in "${codes[@]}"; do
                    printf '  %2d) %s\n' "$index" "${names[$((index - 1))]}"
                    [ "$code" != "$suggested" ] || default_index="$index"
                    index=$((index + 1))
                done
                while :; do
                    printf '%s' "$(msg "Calendário de datas especiais [$default_index]: " "Calendar of special dates [$default_index]: ")"
                    read -r choice || choice=""
                    choice="${choice:-$default_index}"
                    if [[ "$choice" =~ ^[0-9]{1,2}$ ]] && [ "$((10#$choice))" -ge 1 ] && [ "$((10#$choice))" -le "${#codes[@]}" ]; then
                        CERT_COUNTRY="${codes[$((10#$choice - 1))]}"
                        break
                    fi
                    warn "$(msg "Digite um número de 1 a ${#codes[@]}." "Type a number from 1 to ${#codes[@]}.")"
                done
            fi
        fi
        CERTIFICATES="${CERTIFICATES:-yes}"
        CERT_COUNTRY="${CERT_COUNTRY:-$suggested}"
    fi
    export XLX_CERTIFICATES="$CERTIFICATES" XLX_CERT_COUNTRY="$CERT_COUNTRY"
}

bootstrap_install_prerequisites() {
    local package
    local needed=()
    for package in ca-certificates curl file git rsync sqlite3; do
        case "$package" in
            ca-certificates) [ -f /etc/ssl/certs/ca-certificates.crt ] || needed+=("$package") ;;
            curl|file|git|rsync|sqlite3) command -v "$package" >/dev/null 2>&1 || needed+=("$package") ;;
        esac
    done
    [ "${#needed[@]}" -eq 0 ] && return 0

    if [ "$MODE" = "check" ]; then
        info "$(msg "Pré-requisitos pendentes: ${needed[*]}. Eles serão instalados automaticamente na instalação real; o modo --check não altera o servidor." "Prerequisites pending: ${needed[*]}. They will be installed automatically during the real installation; --check does not change the server.")"
        return 0
    fi

    command -v apt-get >/dev/null 2>&1 || fatal "$(msg "apt-get não foi encontrado; não é possível instalar os pré-requisitos." "apt-get was not found; cannot install prerequisites.")"
    info "$(msg "Instalando pré-requisitos automaticamente: ${needed[*]}" "Installing prerequisites automatically: ${needed[*]}")"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    apt-get install -y "${needed[@]}"
    ok "$(msg "Pré-requisitos instalados." "Prerequisites installed.")"
}

validate_os() {
    [ -r /etc/os-release ] || fatal "$(msg "/etc/os-release não encontrado." "/etc/os-release was not found.")"
    source /etc/os-release
    [ "${ID:-}" = "debian" ] || fatal "$(msg "Distribuição não homologada. Use Debian 12." "Unsupported distribution. Use Debian 12.")"
    [ "${VERSION_ID:-}" = "12" ] || fatal "$(msg "Versão não homologada: Debian ${VERSION_ID:-desconhecida}. Use Debian 12." "Unsupported version: Debian ${VERSION_ID:-unknown}. Use Debian 12.")"
    [ "$(uname -m)" = "x86_64" ] || fatal "$(msg "Arquitetura não homologada: $(uname -m). Use x86_64." "Unsupported architecture: $(uname -m). Use x86_64.")"
    ok "$(msg "Debian 12 x86_64 detectado." "Debian 12 x86_64 detected.")"
}

validate_resources() {
    local mem_mb disk_mb
    mem_mb="$(awk '/MemTotal:/ {print int($2/1024)}' /proc/meminfo)"
    disk_mb="$(df -Pm / | awk 'NR==2 {print $4}')"
    info "$(msg "Memória RAM: ${mem_mb} MB" "RAM: ${mem_mb} MB")"
    info "$(msg "Espaço livre em /: ${disk_mb} MB" "Free space on /: ${disk_mb} MB")"
    [ "$mem_mb" -ge 768 ] || fatal "$(msg "RAM insuficiente. Mínimo: 768 MB." "Not enough RAM. Minimum: 768 MB.")"
    [ "$disk_mb" -ge 4096 ] || fatal "$(msg "Espaço insuficiente. Mínimo: 4 GB livres em /." "Not enough disk space. Minimum: 4 GB free on /.")"
}

validate_network() {
    getent hosts github.com >/dev/null 2>&1 || fatal "$(msg "Falha de DNS: github.com não foi resolvido." "DNS failure: github.com could not be resolved.")"
    if ! command -v curl >/dev/null 2>&1; then
        CHECK_READY="no"
        info "$(msg "DNS validado. curl será instalado automaticamente na instalação real; a verificação HTTPS foi adiada." "DNS validated. curl will be installed automatically during the real installation; the HTTPS check was deferred.")"
        return 0
    fi
    curl -fsSI --connect-timeout 10 https://github.com/ >/dev/null || fatal "$(msg "Sem acesso HTTPS ao GitHub." "Cannot reach GitHub over HTTPS.")"
    ok "$(msg "Rede, DNS e HTTPS validados." "Network, DNS, and HTTPS validated.")"
}

validate_commands() {
    local missing=() command_name
    for command_name in bash awk sed grep find stat sha256sum tar systemctl curl getent df git tee; do
        command -v "$command_name" >/dev/null 2>&1 || missing+=("$command_name")
    done
    if [ "${#missing[@]}" -ne 0 ]; then
        if [ "$MODE" = "check" ]; then
            CHECK_READY="no"
            info "$(msg "Comandos pendentes: ${missing[*]}. A instalação real instalará os pré-requisitos automaticamente." "Commands pending: ${missing[*]}. The real installation will install the prerequisites automatically.")"
            return 0
        fi
        fatal "$(msg "Comandos obrigatórios ausentes: ${missing[*]}. Execute a instalação real para instalar os pré-requisitos automaticamente." "Required commands missing: ${missing[*]}. Run the real installation to install prerequisites automatically.")"
    fi
}

detect_existing_installation() {
    local detected=0
    if [ -x /xlxd/xlxd ]; then warn "$(msg "Binário XLXD existente: /xlxd/xlxd" "Existing XLXD binary: /xlxd/xlxd")"; detected=1; fi
    if systemctl is-active --quiet xlxd 2>/dev/null; then warn "$(msg "Serviço xlxd está ativo." "xlxd service is active.")"; detected=1; fi
    if [ -e /var/www/html/xlxd ] || [ -e /var/www/html/xlx-dashboard ]; then
        warn "$(msg "Dashboard XLX existente detectado." "Existing XLX dashboard detected.")"; detected=1
    fi
    if [ "$detected" -ne 0 ]; then
        if [ "$DASHBOARD_ONLY" = "yes" ]; then
            [ -x /xlxd/xlxd ] || fatal "$(msg "Atualização somente do painel exige um XLXD existente em /xlxd/xlxd." "Dashboard-only update requires an existing XLXD at /xlxd/xlxd.")"
            ok "$(msg "XLXD existente confirmado. O modo somente painel preservará o núcleo do refletor." "Existing XLXD confirmed. Dashboard-only mode will preserve the reflector core.")"
            return 0
        fi
        fatal "$(msg "Instalação XLX ativa detectada. Para atualizar somente o painel, execute: sudo bash install.sh --dashboard-only" "Active XLX installation detected. To update only the dashboard, run: sudo bash install.sh --dashboard-only")"
    fi

    if [ -d /xlxd ] || [ -d /usr/src/xlxd ]; then
        warn "$(msg "Foram encontrados vestígios de uma instalação anterior." "Old installation remnants were found.")"
        [ "$ALLOW_REMNANTS" = "yes" ] || fatal "$(msg "Revise os vestígios. Se souber que são inativos, execute novamente com --allow-remnants. Essa opção NÃO apaga arquivos." "Review the remnants. If you know they are inactive, run again with --allow-remnants. This option does NOT delete files.")"
    fi
    ok "$(msg "Nenhuma instalação XLX ativa foi detectada." "No active XLX installation detected.")"
}

create_inventory_and_backup() {
    local stamp backup manifest path
    stamp="$(date +%Y%m%d_%H%M%S)"
    backup="${BACKUP_ROOT}/${stamp}"
    manifest="${backup}/manifest.txt"
    mkdir -p "$backup"; chmod 700 "$backup"; : > "$manifest"

    for path in /etc/apache2 /etc/nginx /etc/php/8.2/fpm /etc/systemd/system /etc/ufw /etc/nftables.conf /var/www/html /xlxd /usr/src/xlxd /usr/src/XLXEcho /usr/src/XLX_Dark_Dashboard; do
        [ ! -e "$path" ] || printf '%s\n' "$path" >> "$manifest"
    done

    if [ -s "$manifest" ]; then
        info "$(msg "Criando backup preventivo: $backup/pre-installation.tar.gz" "Creating safety backup: $backup/pre-installation.tar.gz")"
        tar --one-file-system --ignore-failed-read -czpf "$backup/pre-installation.tar.gz" -T "$manifest"
        sha256sum "$backup/pre-installation.tar.gz" > "$backup/pre-installation.tar.gz.sha256"
        sha256sum -c "$backup/pre-installation.tar.gz.sha256" >/dev/null
        ok "$(msg "Backup preventivo criado e verificado." "Safety backup created and verified.")"
    else
        info "$(msg "Nenhum caminho existente exigiu backup preventivo." "No existing paths required a safety backup.")"
    fi
}

prepare_source() {
    local source_installer="$ROOT_DIR/vendor/pp5pk-installer/installer.sh"
    local actual_hash
    [ -f "$source_installer" ] || fatal "$(msg "Instalador-base versionado não encontrado no repositório." "Versioned base installer was not found in this repository.")"
    mkdir -p "$SOURCE_DIR/templates"
    install -m 0700 "$source_installer" "$SOURCE_DIR/installer.sh"
    for template in xlx_log.service xlx_log.sh xlx_logrotate.conf apache.tbd.conf uninstaller.sh; do
        [ -f "$ROOT_DIR/vendor/pp5pk-installer/templates/$template" ] || fatal "$(msg "Template-base ausente: $template" "Base template is missing: $template")"
        install -m 0644 "$ROOT_DIR/vendor/pp5pk-installer/templates/$template" "$SOURCE_DIR/templates/$template"
    done
    actual_hash="$(sha256sum "$SOURCE_DIR/installer.sh" | awk '{print $1}')"
    [ "$actual_hash" = "$EXPECTED_INSTALLER_SHA256" ] || fatal "$(msg "SHA-256 do instalador-base divergente. Esperado=$EXPECTED_INSTALLER_SHA256 Obtido=$actual_hash" "Base installer SHA-256 mismatch. Expected=$EXPECTED_INSTALLER_SHA256 Got=$actual_hash")"
    bash -n "$SOURCE_DIR/installer.sh"
    find "$SOURCE_DIR/templates" -type f -name '*.sh' -exec bash -n {} \;
    ok "$(msg "Instalador-base local versionado e validado." "Versioned local base installer validated.")"
    info "$(msg "Fonte local: vendor/pp5pk-installer" "Local source: vendor/pp5pk-installer")"
    info "SHA-256: $actual_hash"
}

localize_base_installer() {
    local source="$SOURCE_DIR/installer.sh"
    local translated="$SOURCE_DIR/installer.runtime.sh"

    cp -- "$source" "$translated"
    local state_hook="$SOURCE_DIR/.xlx-modern-state-hook"
    cat > "$state_hook" <<'HOOK'
if [ -n "${XLX_MODERN_STATE_FILE:-}" ]; then
    {
        printf "REFLECTOR_NAME=%q\\n" "$XRFNUM"
        printf "REFLECTOR_TITLE=%q\\n" "$HEADER"
        printf "REFLECTOR_DESCRIPTION=%q\\n" "$COMMENT"
        printf "SYSOP_CALLSIGN=%q\\n" "$CALLSIGN"
        printf "COUNTRY=%q\\n" "$COUNTRY"
        printf "TIMEZONE=%q\\n" "$TIMEZONE"
        printf "DOMAIN=%q\\n" "$XLXDOMAIN"
        printf "CONTACT_EMAIL=%q\\n" "$EMAIL"
        printf "LOCATION=%q\\n" "${MODERN_LOCATION:-}"
        printf "YSF_ID=%q\\n" "${MODERN_YSF_ID:-}"
        printf "MODULE_COUNT=%q\\n" "$MODQTD"
        printf "ENABLE_HTTPS=%q\\n" "$INSTALL_SSL"
        printf "XLX_CONTROL_USERNAME=%q\\n" "${CONTROL_USERNAME:-}"
        printf "XLX_CONTROL_PASSWORD=%q\\n" "${CONTROL_PASSWORD:-}"
        printf "XLX_ADMIN_SLUG=%q\\n" "${ADMIN_SLUG:-admin}"
    } > "$XLX_MODERN_STATE_FILE"
    chmod 0600 "$XLX_MODERN_STATE_FILE"
fi
HOOK

    # Many VPS providers block ping: test the connection the installer really uses.
    sed -i \
        -e '/center_wrap_color \$BLUE_BRIGHT "\$ICON_INFO UPDATING OS\.\.\."/r '"$state_hook" \
        -e '/center_wrap_color \$BLUE_BRIGHT "\$ICON_INFO INSTALLING DASHBOARD\.\.\."/,/^# SSL install$/ { /^# SSL install$/! s/^/# XLX_MODERN_SKIPPED: /; }' \
        -e 's|if \[ "\$INSTALL_SSL" == "Y" \]; then|if false; then # XLX Modern Dashboard configures TLS|' \
        -e '/^#  Starting users_db timer$/,/^#  Starting xlx_log service$/ { /^#  Starting xlx_log service$/! s/^/# XLX_MODERN_SKIPPED: /; }' \
        -e '/^# Check if update_db.sh file exist$/,/^# Check if echo service is running/ { /^# Check if echo service is running/! s/^/# XLX_MODERN_SKIPPED: /; }' \
        -e 's|if ping -c 1 -W 2 google.com &>/dev/null; then|if curl -fsSI --connect-timeout 10 https://github.com/ >/dev/null 2>\&1; then|' \
        -e 's|\$XLXCONFIG|/xlxd/xlxd.cfg|g' \
        "$translated"
    rm -f "$state_hook"


    # Strict language isolation. The language chooser above is the only
    # intentionally bilingual screen because no language has been selected yet.
    # After selection, English stays native English and pt-BR becomes pt-BR only.
    if [ "$UI_LANG" = "pt-BR" ]; then
        sed -i \
            -e 's|XLX MULTIPROTOCOL AMATEUR RADIO REFLECTOR INSTALLER PROGRAM|INSTALADOR DO REFLETOR XLX MULTIPROTOCOLO|' \
            -e 's|Next, you will be asked some questions\. Answer with the requested information or, if applicable, to accept the suggested value, press \[ENTER\]|A seguir, responda às perguntas. Para aceitar um valor sugerido, pressione [ENTER].|' \
            -e 's|At any prompt, type X and press \[ENTER\] to cancel the installation\.|Em qualquer pergunta, digite X e pressione [ENTER] para cancelar a instalação.|' \
            -e 's|REFLECTOR DATA INPUT|DADOS DO REFLETOR|' \
            -e 's|Mandatory|Obrigatório|g' \
            -e 's|Suggested:|Sugerido:|g' \
            -e 's|Using:|Usando:|g' \
            -e 's|Installation cancelled by user\. No changes were made to the system\.|Instalação cancelada pelo usuário. Nenhuma alteração foi feita no sistema.|g' \
            -e 's|01\. XLX Reflector ID, 3 alphanumeric characters\. (e\.g\., 026, 724, PNY)|01. ID do refletor XLX: 3 caracteres alfanuméricos (ex.: 026, 724, PNY)|' \
            -e 's|Invalid ID\. Must be exactly 3 characters (A-Z and/or 0-9)\. Try again!|ID inválido. Use exatamente 3 caracteres (A-Z e/ou 0-9). Tente novamente!|' \
            -e 's|02\. Dashboard FQDN (fully qualified domain name)\. (e\.g\., xlx026\.net)|02. Domínio completo FQDN do painel (ex.: xlx026.net)|' \
            -e 's|Invalid domain\. Must be a valid FQDN (e\.g\., xlx026\.net)\.|Domínio inválido. Informe um FQDN válido (ex.: xlx026.net).|' \
            -e 's|03\. Sysop e-mail address|03. E-mail do sysop|' \
            -e 's|Invalid email format\. (e\.g\., user@domain\.com)\.|Formato de e-mail inválido (ex.: usuario@dominio.com).|' \
            -e 's|04\. Sysop callsign\. Only letters and numbers allowed, max 6 characters\.|04. Indicativo do sysop: somente letras e números, máximo 6 caracteres.|' \
            -e 's|Invalid callsign\. Use only letters and numbers, 3 - 6 characters\.|Indicativo inválido. Use somente letras e números, de 3 a 6 caracteres.|' \
            -e 's|05\. Reflector country name\.|05. Nome do país do refletor.|' \
            -e 's|This field is mandatory and cannot be empty\. Try again!|Este campo é obrigatório e não pode ficar vazio. Tente novamente!|g' \
            -e 's|06\. Local timezone\. Detected:|06. Fuso horário local detectado:|' \
            -e 's|Press ENTER to keep it or type another timezone\.|Pressione ENTER para manter ou informe outro fuso.|' \
            -e 's|06\. What is the local timezone? (e\.g\., America/Sao_Paulo, UTC, GMT-3)|06. Qual é o fuso horário local? (ex.: America/Sao_Paulo, UTC, GMT-3)|' \
            -e 's|Invalid timezone\. Please try again\.|Fuso horário inválido. Tente novamente.|' \
            -e 's|Warning: Timezone file not found\. Using system default\.|Atenção: arquivo de fuso horário não encontrado. Usando o padrão do sistema.|' \
            -e 's|Selected timezone:|Fuso horário selecionado:|' \
            -e 's|IMPORTANT: Linux POSIX GMT zones use inverted sign notation\.|IMPORTANTE: as zonas GMT POSIX do Linux usam sinal invertido.|' \
            -e 's|Confirm this timezone? (Y/N, ENTER = Y)|Confirmar este fuso horário? (S/N, ENTER = S)|' \
            -e 's|Please inform your timezone or press ENTER to accept detected\.|Informe seu fuso horário ou pressione ENTER para aceitar o detectado.|' \
            -e 's|07\. Comment to XLX Reflectors list\.|07. Comentário para a lista de refletores XLX.|' \
            -e 's|Comment must be max 100 characters\. Please try again!|O comentário deve ter no máximo 100 caracteres. Tente novamente!|' \
            -e 's|08\. Custom text for the dashboard tab\. (max 25 characters)|08. Texto da aba do painel (máximo 25 caracteres)|' \
            -e 's|Tab page text must be max 25 characters\. Please try again!|O texto da aba deve ter no máximo 25 caracteres. Tente novamente!|' \
            -e 's|09\. Custom text on footer of the dashboard webpage\.|09. Texto do rodapé do painel.|' \
            -e 's|Footer must be max 50 characters\. Please try again!|O rodapé deve ter no máximo 50 caracteres. Tente novamente!|' \
            -e 's|10\. Create an SSL certificate (https) for the dashboard webpage? (Y/N)|10. Criar certificado SSL/HTTPS para o painel? (S/N)|' \
            -e 's|11\. Install Echo Test on module E? (Y/N)|11. Instalar Echo Test no módulo E? (S/N)|' \
            -e "s|Please enter 'Y' or 'N'\.|Digite 'S' ou 'N'.|g" \
            -e 's|12\. Number of active modules for the DStar Reflector\.|12. Quantidade de módulos ativos do refletor D-STAR.|' \
            -e 's|Must be a number between \([^ ]*\) and 26\. Try again!|Informe um número entre \1 e 26. Tente novamente!|' \
            -e 's|13\. YSF Reflector UDP port number\. (1-65535)|13. Porta UDP do refletor YSF (1-65535)|' \
            -e 's|Must be a number between 1 and 65535\. Try again!|Informe um número entre 1 e 65535. Tente novamente!|' \
            -e 's|Warning: Port \([^ ]*\) appears to be in use\.|Atenção: a porta \1 parece estar em uso.|' \
            -e 's|Do you want to continue anyway? (Y/N)|Deseja continuar mesmo assim? (S/N)|' \
            -e 's|Please enter a different port, or \[ENTER\] to accept suggested\.|Informe outra porta ou pressione [ENTER] para aceitar a sugerida.|' \
            -e 's|Please answer Y or N\.|Responda S ou N.|g' \
            -e 's|14\. YSF Wires-X frequency\. In Hertz, 9 digits\.|14. Frequência YSF Wires-X em Hertz, 9 dígitos.|' \
            -e 's|Must be exactly 9 numeric digits (e\.g\., 433125000)\. Try again!|Informe exatamente 9 dígitos numéricos (ex.: 433125000). Tente novamente!|' \
            -e 's|15\. Auto-link YSF to a module? (Y/N)|15. Vincular YSF automaticamente a um módulo? (S/N)|' \
            -e 's|16\. Module to Auto-link YSF\.|16. Módulo para vínculo automático YSF.|' \
            -e 's|One of|Uma das opções|g' \
            -e 's|Choose from|Escolha de|g' \
            -e 's|Invalid entry\. Valid modules are:|Entrada inválida. Módulos válidos:|' \
            -e 's|Invalid entry\. Choose from|Entrada inválida. Escolha de|' \
            -e 's|17\. City and state/region shown on the dashboard\.|17. Cidade e estado/região exibidos no painel.|' \
            -e 's|18\. YSF reflector ID shown on the dashboard\. (1-8 digits)|18. ID do refletor YSF exibido no painel (1-8 dígitos)|' \
            -e 's|Invalid YSF ID\. Use 1 to 8 digits\.|ID YSF inválido. Use de 1 a 8 dígitos.|' \
            -e 's|19\. Private Admin username\. (3-64 characters)|19. Usuário do Admin privado (3-64 caracteres)|' \
            -e 's|Use 3 to 64 characters: letters, numbers, dot, underscore or hyphen\.|Use de 3 a 64 caracteres: letras, números, ponto, sublinhado ou hífen.|' \
            -e 's|20\. Private Admin URL name\.|20. Nome da URL privada do Admin.|' \
            -e 's|Use 2 to 32 characters: lowercase letters, numbers and hyphens; choose a name that does not conflict with a public dashboard route\.|Use de 2 a 32 caracteres: letras minúsculas, números e hífens; escolha um nome que não conflite com uma rota pública do painel.|' \
            -e 's|21\. Private Admin password\. (minimum 8 characters)|21. Senha do Admin privado (mínimo 8 caracteres)|' \
            -e 's|Repeat password:|Repita a senha:|' \
            -e 's|Password must contain at least 8 characters\.|A senha deve conter pelo menos 8 caracteres.|' \
            -e 's|Passwords do not match\. Try again\.|As senhas não coincidem. Tente novamente.|' \
            -e 's|password defined (not displayed)|senha definida (não exibida)|g' \
            -e 's|PLEASE REVIEW YOUR SETTINGS:|REVISE AS CONFIGURAÇÕES:|' \
            -e 's|Reflector ID:|ID do refletor:|g' \
            -e 's|Callsign:|Indicativo:|g' \
            -e 's|Country:|País:|g' \
            -e 's|Time Zone:|Fuso horário:|g' \
            -e 's|XLX list comment:|Comentário da lista XLX:|g' \
            -e 's|Tab page text:|Texto da aba:|g' \
            -e 's|Dashboard footnote:|Rodapé do painel:|g' \
            -e 's|SSL certification:|Certificado SSL:|g' \
            -e 's|Modules:|Módulos:|g' \
            -e 's|YSF frequency:|Frequência YSF:|g' \
            -e 's|YSF Auto-link:|Vínculo automático YSF:|g' \
            -e 's|YSF module:|Módulo YSF:|g' \
            -e 's|City / region:|Cidade / região:|g' \
            -e 's|YSF reflector ID:|ID do refletor YSF:|g' \
            -e 's|Admin username:|Usuário Admin:|g' \
            -e 's|Admin password:|Senha Admin:|g' \
            -e 's|Settings correct? Press \[ENTER\] to confirm, type a question number to edit it, or \[X\] to cancel the installation\.|Configurações corretas? Pressione [ENTER] para confirmar, digite o número da pergunta para editar ou [X] para cancelar a instalação.|' \
            -e 's|Information verified, installation starting!|Informações verificadas, iniciando a instalação!|' \
            -e 's|Installation cancelled by user\.|Instalação cancelada pelo usuário.|g' \
            -e 's|Minimum modules changed\. Please reconfigure question 12\.|O mínimo de módulos mudou. Reconfigure a pergunta 12.|' \
            -e 's|Echo Test removed\. Module minimum is now 1\.|Echo Test removido. O mínimo de módulos agora é 1.|' \
            -e 's|Selected YSF Auto-link module is no longer valid, choose another\.|O módulo selecionado para vínculo automático YSF não é mais válido; escolha outro.|' \
            -e 's|Module range changed\. Please reconfigure question 16\.|O intervalo de módulos mudou. Reconfigure a pergunta 16.|' \
            -e 's|Question 16 is not active\.|A pergunta 16 não está ativa.|' \
            -e 's|Invalid input\. Press \[ENTER\] to confirm, enter a question number (1-21), or \[X\] to cancel\.|Entrada inválida. Pressione [ENTER] para confirmar, informe uma pergunta (1-21) ou [X] para cancelar.|' \
            -e 's|UPDATING OS\.\.\.|ATUALIZANDO O SISTEMA...|g' \
            -e 's|Full operating-system upgrade skipped by design; only required dependencies will be installed\.|A atualização completa do sistema foi ignorada por projeto; somente as dependências necessárias serão instaladas.|' \
            -e 's|Timezone adjustment:|Ajuste de fuso horário:|' \
            -e 's|Applying new timezone:|Aplicando novo fuso horário:|' \
            -e 's|Detected system timezone preserved:|Fuso horário detectado preservado:|' \
            -e 's|System updated successfully!|Sistema atualizado com sucesso!|' \
            -e 's|INSTALLING DEPENDENCIES\.\.\.|INSTALANDO DEPENDÊNCIAS...|g' \
            -e 's|PHP version:|Versão do PHP:|' \
            -e 's|Dependencies installed!|Dependências instaladas!|' \
            -e 's|DOWNLOADING THE XLX APP\.\.\.|BAIXANDO O XLX...|g' \
            -e 's|Cloning repository\.\.\.|Clonando repositório...|g' \
            -e 's|Seeding customizations\.\.\.|Aplicando personalizações...|g' \
            -e 's|Reflector |Refletor |g' \
            -e 's|Ethernet IP address:|Endereço IP Ethernet:|' \
            -e 's|Public IP address:|Endereço IP público:|' \
            -e 's|Network adapter name:|Nome do adaptador de rede:|' \
            -e 's|Repository cloned and customizations applied!|Repositório clonado e personalizações aplicadas!|' \
            -e 's|COMPILING\.\.\.|COMPILANDO...|g' \
            -e 's|COMPILATION SUCCESSFUL!!!|COMPILAÇÃO CONCLUÍDA COM SUCESSO!!!|' \
            -e 's|Compilation FAILED\. Check the output for errors\.|A compilação FALHOU. Verifique a saída para identificar os erros.|' \
            -e 's|COPYING COMPONENTS\.\.\.|COPIANDO COMPONENTES...|g' \
            -e 's|Downloading DMR ID file\.\.\.|Baixando arquivo de IDs DMR...|g' \
            -e 's|Downloading\.\.\.|Baixando...|g' \
            -e 's|File size:|Tamanho do arquivo:|' \
            -e 's|DMR ID download: SUCCESS|Download de IDs DMR: SUCESSO|g' \
            -e 's|DMR ID file downloaded successfully\.|Arquivo de IDs DMR baixado com sucesso.|' \
            -e 's|DMR ID download: FAILED|Download de IDs DMR: FALHOU|g' \
            -e 's|Creating custom XLX log\.\.\.|Criando log personalizado do XLX...|g' \
            -e 's|Components copied and configured!|Componentes copiados e configurados!|' \
            -e 's|INSTALLING ECHO TEST SERVER\.\.\.|INSTALANDO SERVIDOR DE TESTE ECHO...|g' \
            -e 's|Compiling Echo Test\.\.\.|Compilando Echo Test...|g' \
            -e 's|Copying files and adjusting properties\.\.\.|Copiando arquivos e ajustando propriedades...|g' \
            -e 's|Echo Test server successfully installed!|Servidor Echo Test instalado com sucesso!|' \
            -e 's|Configuration completed!|Configuração concluída!|g' \
            -e 's|STARTING \(.*\) REFLECTOR\.\.\.|INICIANDO REFLETOR \1...|g' \
            -e 's|Initializing XLX log|Inicializando log XLX|g' \
            -e 's|Initializing Echo Test|Inicializando Echo Test|g' \
            -e 's|Initialization completed!|Inicialização concluída!|g' \
            -e 's|Running post-installation validation\.\.\.|Executando validação pós-instalação...|g' \
            -e 's|XLXD binary found|Binário XLXD encontrado|g' \
            -e 's|XLXD service is running|Serviço XLXD está ativo|g' \
            -e 's|XLX log service is running|Serviço de log XLX está ativo|g' \
            -e 's|Echo Test service is running|Serviço Echo Test está ativo|g' \
            -e 's|REFLECTOR INSTALLED SUCCESSFULLY!!!|REFLETOR INSTALADO COM SUCESSO!!!|g' \
            -e 's|Your Reflector \(.*\) is now installed and running!|Seu refletor \1 está instalado e em funcionamento!|g' \
            -e 's|For Public Reflectors:|Para refletores públicos:|g' \
            -e '/^[[:space:]]*INSTALL_SSL=$(echo /a\        [[ "$INSTALL_SSL" == "S" ]] && INSTALL_SSL="Y"' \
            -e '/^[[:space:]]*INSTALL_ECHO=$(echo /a\        [[ "$INSTALL_ECHO" == "S" ]] && INSTALL_ECHO="Y"' \
            -e '/^[[:space:]]*PORT_ANSWER=$(echo /a\                [[ "$PORT_ANSWER" == "S" ]] && PORT_ANSWER="Y"' \
            -e '/^[[:space:]]*AUTOLINK_USER=$(echo /a\        [[ "$AUTOLINK_USER" == "S" ]] && AUTOLINK_USER="Y"' \
            -e '/^[[:space:]]*CONFIRM_TZ=$(echo /a\        [[ "$CONFIRM_TZ" == "S" ]] && CONFIRM_TZ="Y"' \
            "$translated"
    fi

    chmod 700 "$translated"
    printf '%s\n' "$translated"
}

show_plan() {
    local dash_lang="${DASHBOARD_LANG:-$(msg "padrão (pt-BR)" "default (pt-BR)")}"
    if [ "$UI_LANG" = "en" ]; then
        cat <<PLAN

REAL INSTALLATION PLAN
----------------------
Before starting, have these details ready:
- XLX reflector ID (3 characters, e.g. 139)
- dashboard domain/FQDN
- sysop e-mail address
- sysop callsign
- country and timezone

The installer will then:
1. Collect reflector information.
2. Install Debian dependencies.
3. Build and install XLXD.
4. Install systemd services.
5. Install XLX Echo when selected.
6. Install the modern dashboard.
7. Configure Nginx + PHP-FPM and HTTPS when selected.
8. Prepare XLX databases.
9. Start and validate services.
10. Provision and validate the native APRS/D-PRS backend.

Current choices:
- Mode: $MODE
- Dashboard language: $dash_lang
- Certificates: ${CERTIFICATES:-current setting} (${CERT_COUNTRY:-current calendar})
- Dashboard directory: $DEFAULT_DASHBOARD_DIR
- APRS/D-PRS: native and mandatory

PLAN
    else
        cat <<PLAN

PLANO DA INSTALAÇÃO REAL
-------------------------
Antes de começar, tenha estes dados em mãos:
- ID do refletor XLX (3 caracteres, ex.: 026)
- domínio/FQDN do dashboard
- e-mail do sysop
- indicativo do sysop
- país e fuso horário

Depois o instalador irá:
1. Coletar os dados do refletor.
2. Instalar dependências Debian.
3. Compilar e instalar o XLXD.
4. Instalar serviços systemd.
5. Instalar XLX Echo quando selecionado.
6. Instalar o dashboard moderno.
7. Configurar Nginx + PHP-FPM e HTTPS quando selecionado.
8. Preparar as bases do XLX.
9. Iniciar e validar os serviços.
10. Provisionar e validar o backend APRS/D-PRS nativo.

Escolhas atuais:
- Modo: $MODE
- Idioma do dashboard: $dash_lang
- Certificados: ${CERTIFICATES:-configuração atual} (${CERT_COUNTRY:-calendário atual})
- Diretório do dashboard: $DEFAULT_DASHBOARD_DIR
- APRS/D-PRS: nativo e obrigatório

PLAN
    fi
}

run_check() {
    section "$(msg "RESULTADO DA PRÉ-VALIDAÇÃO" "PRE-INSTALLATION CHECK RESULT")"
    ok "$(msg "Sistema compatível." "Compatible system.")"
    ok "$(msg "Recursos mínimos disponíveis." "Minimum resources available.")"
    if [ "$CHECK_READY" = "yes" ]; then
        ok "$(msg "Pré-requisitos, rede e HTTPS validados." "Prerequisites, network, and HTTPS validated.")"
    else
        ok "$(msg "Servidor compatível. Os pré-requisitos pendentes serão instalados automaticamente na instalação real." "Server is compatible. Pending prerequisites will be installed automatically during the real installation.")"
    fi
    ok "$(msg "Nenhuma instalação ativa será sobrescrita." "No active installation will be overwritten.")"
    ok "$(msg "Commit e SHA-256 confirmados." "Commit and SHA-256 verified.")"

    section "$(msg "PRÉ-VALIDAÇÃO APRS/D-PRS NATIVO" "NATIVE APRS/D-PRS PRE-CHECK")"
    bash "$ROOT_DIR/modules/67-aprs-dprs.sh" --check
    bash "$ROOT_DIR/modules/71-observability.sh" --check

    info "$(msg "Verificação concluída sem erro bloqueante. Para instalar agora, execute: bash install.sh" "Check completed with no blocking error. To install now, run: bash install.sh")"
}

run_dashboard_only_check() {
    section "$(msg "RESULTADO DA VERIFICAÇÃO DO PAINEL" "DASHBOARD UPDATE CHECK RESULT")"
    [ -x /xlxd/xlxd ] || fatal "$(msg "XLXD não encontrado em /xlxd/xlxd." "XLXD was not found at /xlxd/xlxd.")"
    ok "$(msg "XLXD existente encontrado; ele não será reinstalado." "Existing XLXD found; it will not be reinstalled.")"
    if [ -d "$DEFAULT_DASHBOARD_DIR" ]; then
        ok "$(msg "Painel atual encontrado em $DEFAULT_DASHBOARD_DIR." "Current dashboard found at $DEFAULT_DASHBOARD_DIR.")"
    else
        info "$(msg "O painel moderno será instalado em $DEFAULT_DASHBOARD_DIR." "The modern dashboard will be installed at $DEFAULT_DASHBOARD_DIR.")"
    fi
    info "$(msg "Nenhuma alteração foi feita." "No changes were made.")"
}

execute_dashboard_only() {
    local dashboard_dest="$DEFAULT_DASHBOARD_DIR" nginx_was_active="no"
    ! systemctl is-active --quiet nginx || nginx_was_active="yes"
    section "$(msg "ATUALIZANDO SOMENTE O PAINEL MODERNO" "UPDATING ONLY THE MODERN DASHBOARD")"
    info "$(msg "O XLXD existente será preservado; apenas o painel e seus componentes públicos serão atualizados." "The existing XLXD will be preserved; only the dashboard and its public components will be updated.")"
    if [ -n "$DASHBOARD_LANG" ]; then
        INSTALL_DIR="$dashboard_dest" XLX_UI_LANG="$UI_LANG" bash "$ROOT_DIR/modules/60-dashboard-modern.sh" "--lang=$DASHBOARD_LANG"
    else
        INSTALL_DIR="$dashboard_dest" XLX_UI_LANG="$UI_LANG" bash "$ROOT_DIR/modules/60-dashboard-modern.sh"
    fi
    # The dashboard step uses Apache for a moment; put Nginx back in charge.
    if [ "$nginx_was_active" = "yes" ]; then
        XLX_DASHBOARD_DIR="$dashboard_dest" XLX_UI_LANG="$UI_LANG" bash "$ROOT_DIR/modules/70-nginx.sh" "--dashboard-dir=$dashboard_dest"
    fi
    for required_file in "$dashboard_dest/index.php" "$dashboard_dest/config/site.php" "$dashboard_dest/api/status.php" "$dashboard_dest/api/live.php"; do
        [ -s "$required_file" ] || fatal "$(msg "Arquivo obrigatório do painel ausente após atualização: $required_file" "Required dashboard file missing after update: $required_file")"
    done
    XLX_DASHBOARD_DIR="$dashboard_dest" XLX_UI_LANG="$UI_LANG" bash "$ROOT_DIR/dashboard/install/fresh-install-parity.sh"
    systemctl is-active --quiet xlxd || fatal "$(msg "XLXD não está ativo após a atualização do painel; o núcleo não foi reinstalado. Consulte os logs antes de continuar." "XLXD is not active after the dashboard update; the core was not reinstalled. Check the logs before continuing.")"
    section "$(msg "ATUALIZAÇÃO DO PAINEL CONCLUÍDA" "DASHBOARD UPDATE COMPLETE")"
    ok "$(msg "Painel moderno validado e XLXD preservado." "Modern dashboard validated and XLXD preserved.")"
}

execute_installer() {
    local stamp logfile installer_rc failures service dashboard_dest state_file
    stamp="$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$LOG_ROOT"; chmod 700 "$LOG_ROOT"
    logfile="${LOG_ROOT}/install_${stamp}.log"
    section "$(msg "INICIANDO XLX MODERN INSTALLER" "STARTING XLX MODERN INSTALLER")"
    info "$(msg "Log da instalação: $logfile" "Installation log: $logfile")"
    info "$(msg "A próxima tela pertence ao instalador base e solicitará os dados do refletor." "The next screen is the base installer and will ask for reflector information.")"
    local base_installer
    base_installer="$(localize_base_installer)"
    cd "$SOURCE_DIR"
    info "$(msg "Usando o fluxo de perguntas em Português (Brasil)." "Using the English question flow.")"
    state_file="${WORK_ROOT}/runtime/install-input.env"
    install -d -m 0700 "$(dirname "$state_file")"
    : > "$state_file"
    chmod 0600 "$state_file"

    set +e
    XLX_MODERN_STATE_FILE="$state_file" bash "$base_installer" 2>&1 | tee -a "$logfile"
    installer_rc=${PIPESTATUS[0]}
    set -e
    [ "$installer_rc" -eq 0 ] || fatal "$(msg "O instalador base terminou com código $installer_rc. Consulte o log: $logfile" "The base installer exited with code $installer_rc. Check the log: $logfile")"

    source "$state_file"
    export XLX_CONTROL_USERNAME XLX_CONTROL_PASSWORD XLX_ADMIN_SLUG
    [ -n "${DOMAIN:-}" ] || fatal "$(msg "O instalador base não gravou o domínio para validação final." "The base installer did not save the domain for final validation.")"

    section "$(msg "INSTALANDO XLX MODERN DASHBOARD" "INSTALLING XLX MODERN DASHBOARD")"
    if [ -n "$DASHBOARD_LANG" ]; then
        XLX_INSTALL_STATE_FILE="$state_file" XLX_UI_LANG="$UI_LANG" XLX_CONTROL_USERNAME="$XLX_CONTROL_USERNAME" XLX_CONTROL_PASSWORD="$XLX_CONTROL_PASSWORD" XLX_ADMIN_SLUG="$XLX_ADMIN_SLUG" bash "$ROOT_DIR/modules/60-dashboard-modern.sh" "--lang=$DASHBOARD_LANG"
    else
        XLX_INSTALL_STATE_FILE="$state_file" XLX_UI_LANG="$UI_LANG" XLX_CONTROL_USERNAME="$XLX_CONTROL_USERNAME" XLX_CONTROL_PASSWORD="$XLX_CONTROL_PASSWORD" XLX_ADMIN_SLUG="$XLX_ADMIN_SLUG" bash "$ROOT_DIR/modules/60-dashboard-modern.sh"
    fi

    dashboard_dest="${INSTALL_DIR:-$DEFAULT_DASHBOARD_DIR}"

    section "$(msg "ATIVANDO NGINX + PHP-FPM" "ENABLING NGINX + PHP-FPM")"
    XLX_DASHBOARD_DIR="$dashboard_dest" XLX_UI_LANG="$UI_LANG" bash "$ROOT_DIR/modules/70-nginx.sh" "--dashboard-dir=$dashboard_dest"

    section "$(msg "PROVISIONANDO APRS/D-PRS NATIVO" "PROVISIONING NATIVE APRS/D-PRS")"
    XLX_DASHBOARD_DIR="$dashboard_dest" XLX_UI_LANG="$UI_LANG" bash "$ROOT_DIR/modules/67-aprs-dprs.sh" "--dashboard-dir=$dashboard_dest"
    XLX_DASHBOARD_DIR="$dashboard_dest" XLX_UI_LANG="$UI_LANG" bash "$ROOT_DIR/modules/71-observability.sh" "--dashboard-dir=$dashboard_dest"

    if [ "$PROTECTED_CORE" = "yes" ]; then
        section "$(msg "NÚCLEO XLXD PROTEGIDO" "PROTECTED XLXD CORE")"
        info "$(msg "Esta etapa compila o núcleo e pode levar alguns minutos." "This step compiles the core and may take a few minutes.")"
        # A failure here must not lose a working installation: the script puts
        # the standard core back and the installation goes on with it.
        if bash "$ROOT_DIR/scripts/xlxd-protected-core.sh" --build "--ui-lang=$UI_LANG" 2>&1 | tee -a "$logfile" \
            && bash "$ROOT_DIR/scripts/xlxd-protected-core.sh" --install "--ui-lang=$UI_LANG" 2>&1 | tee -a "$logfile"; then
            ok "$(msg "Núcleo protegido ativo." "Protected core is active.")"
        else
            warn "$(msg "O núcleo protegido não foi ativado; o refletor segue com o núcleo padrão." "The protected core was not activated; the reflector keeps the standard core.")"
        fi
    fi

    section "$(msg "VALIDANDO O ESTADO FINAL DO PAINEL" "VALIDATING FINAL DASHBOARD STATE")"
    XLX_EXPECT_WEB_STACK=nginx XLX_DASHBOARD_DIR="$dashboard_dest" XLX_UI_LANG="$UI_LANG" bash "$ROOT_DIR/dashboard/install/fresh-install-parity.sh"

    section "$(msg "VALIDAÇÃO PÓS-INSTALAÇÃO" "POST-INSTALLATION VALIDATION")"
    failures=0
    for service in nginx php8.2-fpm xlxd; do
        if systemctl is-active --quiet "$service"; then
            ok "$(msg "Serviço $service ativo." "$service service is active.")"
        else
            warn "$(msg "Serviço $service não está ativo." "$service service is not active.")"
            failures=$((failures + 1))
        fi
    done
    if systemctl list-unit-files xlxecho.service --no-legend 2>/dev/null | grep -q .; then
        if systemctl is-active --quiet xlxecho; then
            ok "$(msg "Serviço xlxecho ativo." "xlxecho service is active.")"
        else
            warn "$(msg "XLX Echo foi instalado, mas o serviço está inativo." "XLX Echo is installed, but its service is inactive.")"
            failures=$((failures + 1))
        fi
    fi
    if nginx -t >/dev/null 2>&1; then
        ok "$(msg "Configuração do Nginx válida." "Nginx configuration is valid.")"
    else
        warn "$(msg "A validação da configuração do Nginx falhou." "Nginx configuration validation failed.")"
        failures=$((failures + 1))
    fi
    if systemctl is-active --quiet apache2; then
        warn "$(msg "Apache deveria estar inativo após a migração para Nginx." "Apache should be inactive after the Nginx migration.")"
        failures=$((failures + 1))
    else
        ok "$(msg "Apache inativo, conforme a arquitetura de produção." "Apache inactive, matching the production architecture.")"
    fi
    [ -x /xlxd/xlxd ] || { warn "$(msg "Binário /xlxd/xlxd ausente." "Binary /xlxd/xlxd is missing.")"; failures=$((failures + 1)); }

    for required_file in "$dashboard_dest/index.php" "$dashboard_dest/config/site.php" "$dashboard_dest/api/status.php" "$dashboard_dest/api/live.php"; do
        if [ -s "$required_file" ]; then
            ok "$(msg "Arquivo obrigatório do painel encontrado: $required_file" "Required dashboard file found: $required_file")"
        else
            warn "$(msg "Arquivo obrigatório do painel ausente: $required_file" "Required dashboard file missing: $required_file")"
            failures=$((failures + 1))
        fi
    done
    if [ -f "/etc/nginx/sites-enabled/xlx-modern.conf" ] && grep -Fq "root $dashboard_dest;" "/etc/nginx/sites-enabled/xlx-modern.conf"; then
        ok "$(msg "Servidor Nginx do painel moderno confirmado." "Modern dashboard Nginx server confirmed.")"
    else
        warn "$(msg "Nginx não aponta para $dashboard_dest." "Nginx does not point to $dashboard_dest.")"
        failures=$((failures + 1))
    fi
    if systemctl is-active --quiet xlx-callinghome.timer; then
        ok "$(msg "Timer CallingHome ativo." "CallingHome timer is active.")"
    else
        warn "$(msg "Timer CallingHome inativo." "CallingHome timer is inactive.")"
        failures=$((failures + 1))
    fi

    local dashboard_scheme="http"
    local https_requested=0
    case "${ENABLE_HTTPS:-}" in Y|y|yes|YES) https_requested=1 ;; esac
    if [ -s "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" ] && [ -s "/etc/letsencrypt/live/$DOMAIN/privkey.pem" ]; then
        dashboard_scheme="https"
        ok "$(msg "Certificado HTTPS encontrado para $DOMAIN." "HTTPS certificate found for $DOMAIN.")"
    elif [ "$https_requested" -eq 1 ]; then
        warn "$(msg "HTTPS foi solicitado, mas o certificado ainda está pendente. O painel continuará disponível em HTTP e a instalação não será descartada." "HTTPS was requested, but the certificate is still pending. The dashboard remains available over HTTP and the installation will not be discarded.")"
        info "$(msg "Nova tentativa: xlx-modern-https-retry $DOMAIN $CONTACT_EMAIL" "Retry: xlx-modern-https-retry $DOMAIN $CONTACT_EMAIL")"
    fi
    local dashboard_port="80"
    [ "$dashboard_scheme" = "https" ] && dashboard_port="443"
    if curl --noproxy '*' -fsS --max-time 15 --resolve "$DOMAIN:$dashboard_port:127.0.0.1" "$dashboard_scheme://$DOMAIN/" >/dev/null; then
        ok "$(msg "Painel respondeu localmente por $dashboard_scheme." "Dashboard responded locally over $dashboard_scheme.")"
    else
        warn "$(msg "O painel não respondeu localmente por $dashboard_scheme." "Dashboard did not respond locally over $dashboard_scheme.")"
        failures=$((failures + 1))
    fi

    # End-to-end readiness: do not announce completion unless the actual
    # installed dashboard and native subsystems are reachable/active.
    local base_url="$dashboard_scheme://$DOMAIN"
    local resolve_opt=(--resolve "$DOMAIN:$dashboard_port:127.0.0.1")
    for page in 'ao-vivo' 'conectados' 'modulos' 'digital-lab' 'certificado'; do
        if curl --noproxy '*' -fsS --max-time 15 "${resolve_opt[@]}" "$base_url/?page=$page" >/dev/null; then
            ok "$(msg "Rota do painel pronta: $page" "Dashboard route ready: $page")"
        else
            warn "$(msg "Rota do painel falhou: $page" "Dashboard route failed: $page")"
            failures=$((failures + 1))
        fi
    done
    for api in 'api/status.php' 'api/live.php' 'api/digital-lab.php'; do
        if curl --noproxy '*' -fsS --max-time 15 "${resolve_opt[@]}" "$base_url/$api" >/dev/null; then
            ok "$(msg "API pronta: $api" "API ready: $api")"
        else
            warn "$(msg "API falhou: $api" "API failed: $api")"
            failures=$((failures + 1))
        fi
    done
    for svc in xlx-aprs-dprs.service xlx-modern-health-monitor.service; do
        if systemctl is-active --quiet "$svc"; then
            ok "$(msg "Serviço ativo: $svc" "Service active: $svc")"
        else
            warn "$(msg "Serviço inativo: $svc" "Service inactive: $svc")"
            failures=$((failures + 1))
        fi
    done
    if [ -n "${XLX_ADMIN_SLUG:-}" ] && [ -f "$dashboard_dest/${XLX_ADMIN_SLUG}/index.php" ]; then
        ok "$(msg "Admin privado instalado em /${XLX_ADMIN_SLUG}/" "Private Admin installed at /${XLX_ADMIN_SLUG}/")"
    else
        warn "$(msg "Admin privado não foi encontrado na URL configurada." "Private Admin was not found at the configured URL.")"
        failures=$((failures + 1))
    fi

    if [ "$failures" -ne 0 ]; then
        fatal "$(msg "A instalação terminou, mas $failures validação(ões) falharam. Não considere o servidor pronto. Consulte: $logfile" "Installation finished, but $failures validation check(s) failed. Do not consider the server ready. Check: $logfile")"
    fi

    section "$(msg "INSTALAÇÃO CONCLUÍDA" "INSTALLATION COMPLETE")"
    ok "$(msg "XLX instalado e validações essenciais aprovadas." "XLX installed and essential validation checks passed.")"
    info "$(msg "URL disponível agora: $dashboard_scheme://$DOMAIN" "Available URL now: $dashboard_scheme://$DOMAIN")"
    if [ "$dashboard_scheme" = "http" ] && [ -f /var/lib/xlx-modern/https-status ]; then
        retry_at="$(sed -n 's/^retry_at_utc=//p' /var/lib/xlx-modern/https-status | tail -1)"
        if [ -n "$retry_at" ]; then
            info "$(msg "HTTPS será tentado automaticamente após: $retry_at" "HTTPS will be retried automatically after: $retry_at")"
        fi
    fi
    info "$(msg "Dashboard: $dashboard_dest" "Dashboard: $dashboard_dest")"
    info "$(msg "Log: $logfile" "Log: $logfile")"
    warn "$(msg "Refletor novo: ele pode não aparecer imediatamente nas listas públicas de hotspots. Cadastre-o em https://dvref.com/ e aguarde a propagação antes de testar pela lista pública." "New reflector: it may not appear immediately in public hotspot lists. Register it at https://dvref.com/ and allow propagation before testing through a public list.")"
}

main() {
    clear 2>/dev/null || true
    validate_options
    require_root
    validate_os
    validate_resources
    detect_existing_installation
    bootstrap_install_prerequisites
    validate_commands
    validate_network
    select_ui_language
    select_dashboard_language
    select_certificates
    section "XLX MODERN INSTALLER — PU2PNY"
    if [ "$DASHBOARD_ONLY" = "yes" ]; then
        if [ "$MODE" = "check" ]; then
            run_dashboard_only_check
            exit 0
        fi
        create_inventory_and_backup
        execute_dashboard_only
        exit 0
    fi
    prepare_source
    show_plan
    if [ "$MODE" = "check" ]; then run_check; exit 0; fi
    create_inventory_and_backup
    execute_installer
}

main "$@"
